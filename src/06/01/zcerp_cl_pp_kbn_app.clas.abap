"! <p class="shorttext synchronized" lang="en">Kanban board - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pp_kbn_app</em>
"! (with <em>&source=demo</em> for the sample control cycles, without a
"! system, and <em>&plant=...&supply_area=...</em> to search at once)
"!
"! The kanban control cycles of a plant on a board
"! (<em>z2ui5_cl_cci_kanban</em>): one column per status of a container -
"! empty, in process, in transit, full, in use, and waiting folded away -
"! one card per container with its material, its quantity, the supply area,
"! the strategy of its control cycle and the element that replenishes it. A
"! container is dragged on into its next status: in use to empty sends the
"! signal (a purchase order, a planned order or a reservation is created),
"! a delivery that arrives makes it full. Backwards in the cycle, and in
"! transit for what is made in-house, the app refuses and puts the card
"! back. The screen and the code are English.
"!
"! The containers come from a <em>zcerp_if_pp_kbn_source</em>:
"! zcerp_cl_pp_kbn_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock - the four
"! control cycles of plant 1000 (zcerp_cl_99_app_source, set in every
"! roundtrip); the board starts with that plant.
CLASS zcerp_cl_pp_kbn_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.

    " the board
    DATA t_column    TYPE z2ui5_cl_cci_kanban=>ty_t_column.
    DATA t_card      TYPE z2ui5_cl_cci_kanban=>ty_t_card.
    DATA board_title TYPE string.
    DATA has_board   TYPE abap_bool.

    "! The status of a container in words
    CLASS-METHODS status_word
      IMPORTING
        status        TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! Whether a container may go from one status to another: forward in the
    "! cycle waiting - empty - in process - in transit - full - in use, and
    "! from full or in use back to empty or waiting; never in transit when
    "! it is made in-house
    "! @parameter result | why not, in words - initial: it may
    CLASS-METHODS move_check
      IMPORTING
        from          TYPE string
        to            TYPE string
        strategy      TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The columns of the board: one per status, each with the number of its
    "! containers
    CLASS-METHODS columns_map
      IMPORTING
        containers    TYPE zcerp_if_pp_kbn_source=>ty_t_container
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_kanban=>ty_t_column.

    "! The cards of the board: one per container
    CLASS-METHODS cards_map
      IMPORTING
        containers    TYPE zcerp_if_pp_kbn_source=>ty_t_container
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_kanban=>ty_t_card.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_pp_kbn_source.
    " the containers as read last - a refused move puts the card back
    DATA containers  TYPE zcerp_if_pp_kbn_source=>ty_t_container.

    METHODS view_display.
    METHODS on_event.
    METHODS board_load.
    METHODS board_show.
    METHODS card_move.
    METHODS card_press.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pp_kbn_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_kbn_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT`       label = `Plant` )
                            ( name = `SUPPLY_AREA` label = `Supply area` )
                            ( name = `MATERIAL`    label = `Material` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `PLANT`
                            val   = client->get_start_param( `plant` )
                            upper = abap_true ).
      selection->set_value( name  = `SUPPLY_AREA`
                            val   = client->get_start_param( `supply_area` )
                            upper = abap_true ).
      IF selection->is_empty( ) = abap_true.
        selection->set_value( name  = `PLANT`
                              val   = user_default( `WRK` )
                              upper = abap_true ).
      ENDIF.
      IF selection->is_empty( ) = abap_false.
        board_load( ).
      ELSE.
        strip->set( `Please enter a plant, a supply area or a material and search.` ).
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

    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`      v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PP_KBN_APP`
        title = `Kanban board` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` )
            )->a( n = `class` v = `sapUiTinyMarginEnd`
        )->tag( `Text`
            )->a( n = `text` v = `Drag a container to the next status: In use to Empty triggers the replenishment, a delivery makes it full.` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(board) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_board )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    board->tag( `Title`
        )->a( n = `text`  v = client->_bind( board_title )
        )->a( n = `level` v = `H3`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).

    z2ui5_cl_cci_kanban=>render(
        view        = board
        columns     = client->_bind( t_column )
        cards       = client->_bind( t_card )
        columnwidth = `14rem`
        height      = `560px`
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
      WHEN `SEARCH`.
        board_load( ).
      WHEN `MOVE`.
        card_move( ).
      WHEN `CARD`.
        card_press( ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pp_kbn_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD board_load.

    CLEAR containers.
    strip->clear( ).

    TRY.
        source_get( )->containers_read( EXPORTING filter     = VALUE #( plant       = selection->range( name  = `PLANT`
                                                                                                         upper = abap_true )
                                                                         supply_area = selection->range( name  = `SUPPLY_AREA`
                                                                                                         upper = abap_true )
                                                                         material    = selection->range( name  = `MATERIAL`
                                                                                                         upper = abap_true ) )
                                        IMPORTING containers = containers
                                                  messages   = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          CLEAR containers.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
        ELSEIF containers IS INITIAL.
          strip->set( `No kanban control cycles for the selection.` ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        CLEAR containers.
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

    board_show( ).

  ENDMETHOD.

  METHOD board_show.

    DATA lt_cycle TYPE string_table.

    t_column = columns_map( containers ).
    t_card   = cards_map( containers ).
    LOOP AT containers INTO DATA(ls_container).
      IF NOT line_exists( lt_cycle[ table_line = ls_container-cycle ] ).
        INSERT ls_container-cycle INTO TABLE lt_cycle.
      ENDIF.
    ENDLOOP.
    board_title = |{ lines( lt_cycle ) } control cycles, { lines( containers ) } containers|.
    has_board   = xsdbool( containers IS NOT INITIAL ).

  ENDMETHOD.

  METHOD card_move.

    DATA lt_message TYPE string_table.
    DATA lv_error   TYPE abap_bool.

    DATA(lv_key)  = client->get_event_arg( ).
    DATA(lv_from) = client->get_event_arg( 2 ).
    DATA(lv_to)   = client->get_event_arg( 3 ).
    DATA(ls_container) = VALUE #( containers[ container = lv_key ] OPTIONAL ).
    IF ls_container IS INITIAL OR lv_from = lv_to.
      " moved inside its column: the order of the cards is the user's
      RETURN.
    ENDIF.

    DATA(lv_refused) = move_check( from     = lv_from
                                   to       = lv_to
                                   strategy = ls_container-strategy ).
    IF lv_refused IS NOT INITIAL.
      " the card goes back where it was
      board_show( ).
      strip->set( val  = |Container { ls_container-cycle }/{ ls_container-number }: { lv_refused }|
                  type = `Warning` ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->status_set( EXPORTING container = lv_key
                                             status    = lv_to
                                   IMPORTING messages  = lt_message
                                             is_error  = lv_error ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error   = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.

    board_load( ).
    IF lv_error = abap_true.
      strip->set( val  = |Container { ls_container-cycle }/{ ls_container-number } stays { status_word( lv_from ) }: | &&
                         concat_lines_of( table = lt_message
                                          sep   = ` ` )
                  type = `Error` ).
    ELSE.
      DATA(ls_new) = VALUE #( containers[ container = lv_key ] OPTIONAL ).
      DATA(lv_text) = |Container { ls_container-cycle }/{ ls_container-number } ({ ls_container-material }) is now { status_word( lv_to ) }.|.
      IF lv_to = zcerp_if_pp_kbn_source=>c_status-empty AND ls_new-element IS NOT INITIAL.
        lv_text = |{ lv_text } Replenishment: { SWITCH string( ls_new-element_kind
                                                         WHEN zcerp_if_pp_kbn_source=>c_element-purchase      THEN `Purchase order`
                                                         WHEN zcerp_if_pp_kbn_source=>c_element-planned_order THEN `Planned order`
                                                         ELSE `Reservation` ) } { ls_new-element }.|.
      ENDIF.
      strip->set( val  = lv_text
                  type = `Success` ).
    ENDIF.

  ENDMETHOD.

  METHOD card_press.

    DATA(ls_container) = VALUE #( containers[ container = client->get_event_arg( ) ] OPTIONAL ).
    IF ls_container IS INITIAL.
      RETURN.
    ENDIF.
    strip->set( |Control cycle { ls_container-cycle }, container { ls_container-number } ({ ls_container-carrier }): | &&
                |{ ls_container-material } { ls_container-description }, plant { ls_container-plant }, | &&
                |supply area { ls_container-supply_area } - { status_word( ls_container-status ) } since | &&
                |{ zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_container-changed_date
                                                                       format = `DD.MM.YYYY` ) } | &&
                |{ ls_container-changed_time TIME = ISO }.| ).

  ENDMETHOD.

  METHOD status_word.

    CASE status.
      WHEN zcerp_if_pp_kbn_source=>c_status-waiting.
        result = `Waiting`.
      WHEN zcerp_if_pp_kbn_source=>c_status-empty.
        result = `Empty`.
      WHEN zcerp_if_pp_kbn_source=>c_status-in_process.
        result = `In process`.
      WHEN zcerp_if_pp_kbn_source=>c_status-in_transit.
        result = `In transit`.
      WHEN zcerp_if_pp_kbn_source=>c_status-full.
        result = `Full`.
      WHEN zcerp_if_pp_kbn_source=>c_status-in_use.
        result = `In use`.
      WHEN OTHERS.
        result = |Status { status }|.
    ENDCASE.

  ENDMETHOD.

  METHOD move_check.

    " the place in the cycle: waiting first, in use last
    DATA(lv_cycle) = `123456`.

    IF strlen( from ) <> 1 OR strlen( to ) <> 1 OR lv_cycle NS from OR lv_cycle NS to.
      result = `The kanban board does not know this status.`.
      RETURN.
    ENDIF.
    IF to = from.
      RETURN.
    ENDIF.

    IF to = zcerp_if_pp_kbn_source=>c_status-in_transit AND strategy = zcerp_if_pp_kbn_source=>c_strategy-in_house.
      result = `What production makes is not in transit - from In process it goes straight to Full.`.
      RETURN.
    ENDIF.

    " forward
    IF find( val = lv_cycle sub = to ) > find( val = lv_cycle sub = from ).
      RETURN.
    ENDIF.
    " a full or used container starts again
    IF ( from = zcerp_if_pp_kbn_source=>c_status-full OR from = zcerp_if_pp_kbn_source=>c_status-in_use )
        AND ( to = zcerp_if_pp_kbn_source=>c_status-empty OR to = zcerp_if_pp_kbn_source=>c_status-waiting ).
      RETURN.
    ENDIF.

    result = |From { status_word( from ) } back to { status_word( to ) } is not possible - a container runs in a cycle: | &&
             `Empty, In process, In transit, Full, In use.`.

  ENDMETHOD.

  METHOD columns_map.

    DATA lt_status TYPE string_table.

    lt_status = VALUE #( ( zcerp_if_pp_kbn_source=>c_status-empty )
                         ( zcerp_if_pp_kbn_source=>c_status-in_process )
                         ( zcerp_if_pp_kbn_source=>c_status-in_transit )
                         ( zcerp_if_pp_kbn_source=>c_status-full )
                         ( zcerp_if_pp_kbn_source=>c_status-in_use )
                         ( zcerp_if_pp_kbn_source=>c_status-waiting ) ).

    LOOP AT lt_status INTO DATA(lv_status).
      DATA(lv_count) = 0.
      LOOP AT containers TRANSPORTING NO FIELDS WHERE status = lv_status.
        lv_count = lv_count + 1.
      ENDLOOP.
      INSERT VALUE #( key       = lv_status
                      title     = status_word( lv_status )
                      info      = COND #( WHEN lv_count = 1 THEN `1 container` ELSE |{ lv_count } containers| )
                      state     = SWITCH #( lv_status
                                            WHEN zcerp_if_pp_kbn_source=>c_status-empty      THEN z2ui5_cl_cci_kanban=>cs_state-warning
                                            WHEN zcerp_if_pp_kbn_source=>c_status-in_process THEN z2ui5_cl_cci_kanban=>cs_state-information
                                            WHEN zcerp_if_pp_kbn_source=>c_status-in_transit THEN z2ui5_cl_cci_kanban=>cs_state-information
                                            WHEN zcerp_if_pp_kbn_source=>c_status-full       THEN z2ui5_cl_cci_kanban=>cs_state-success
                                            ELSE z2ui5_cl_cci_kanban=>cs_state-none )
                      " waiting is rare: folded away unless a container waits
                      collapsed = xsdbool( lv_status = zcerp_if_pp_kbn_source=>c_status-waiting AND lv_count = 0 ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD cards_map.

    LOOP AT containers INTO DATA(ls_container).
      DATA(lv_quantity) = COND #( WHEN ls_container-quantity > 0 THEN ls_container-quantity ELSE ls_container-cycle_quantity ).
      DATA(lv_element) = COND string(
          WHEN ls_container-element IS INITIAL THEN ``
          WHEN ls_container-element_kind = zcerp_if_pp_kbn_source=>c_element-purchase      THEN |Purchase order { ls_container-element }|
          WHEN ls_container-element_kind = zcerp_if_pp_kbn_source=>c_element-planned_order THEN |Planned order { ls_container-element }|
          ELSE |Reservation { ls_container-element }| ).
      INSERT VALUE #(
          key      = ls_container-container
          column   = ls_container-status
          title    = condense( |{ ls_container-material } { ls_container-description }| )
          subtitle = |Control cycle { ls_container-cycle } · container { ls_container-number }|
          text     = lv_element
          info     = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_quantity ) } { ls_container-unit }| &&
                     COND string( WHEN ls_container-changed_date IS NOT INITIAL
                                  THEN | · since { ls_container-changed_date+6(2) }.{ ls_container-changed_date+4(2) }. | &&
                                       |{ ls_container-changed_time(2) }:{ ls_container-changed_time+2(2) }| )
          state    = SWITCH #( ls_container-status
                               WHEN zcerp_if_pp_kbn_source=>c_status-empty THEN z2ui5_cl_cci_kanban=>cs_state-warning
                               WHEN zcerp_if_pp_kbn_source=>c_status-full  THEN z2ui5_cl_cci_kanban=>cs_state-success
                               ELSE z2ui5_cl_cci_kanban=>cs_state-none )
          tags     = |{ ls_container-supply_area }, { SWITCH string( ls_container-strategy
                                                                      WHEN zcerp_if_pp_kbn_source=>c_strategy-in_house THEN `In-house production`
                                                                      WHEN zcerp_if_pp_kbn_source=>c_strategy-transfer THEN `Stock transfer`
                                                                      ELSE `External procurement` ) }| ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
