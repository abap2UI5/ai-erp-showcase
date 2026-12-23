"! <p class="shorttext synchronized" lang="en">Warehouse monitor - wall screen</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_whm_app_wall</em>
"!
"! The monitor for the screen that hangs in the hall: nothing to click, the
"! plan as large as the screen, and every twenty seconds another view - the
"! whole storage, then one hall after the other, each time round in another
"! colouring. The stock is read again with every change.
"!
"! The data is the monitor's (<em>zcerp_cl_ewm_whm_sources</em>): the
"! system's, or with <em>?source=demo</em> the mock of business-api - the
"! source it was started with is set in every roundtrip
"! (zcerp_cl_99_app_source).
CLASS zcerp_cl_ewm_whm_app_wall DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_kpi,
        label TYPE string,
        value TYPE string,
      END OF ty_s_kpi.

    DATA t_kpi  TYPE STANDARD TABLE OF ty_s_kpi WITH EMPTY KEY.
    DATA t_item TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.
    DATA t_area TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.
    DATA fit    TYPE string.
    DATA title  TYPE string.
    DATA legend TYPE string.
    " the data could not be read: why, and the way to the sample
    DATA failed TYPE abap_bool.

    "! @parameter source | demo for the sample data of business-api; empty: the start parameter decides
    METHODS constructor
      IMPORTING
        source TYPE string OPTIONAL.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client TYPE REF TO z2ui5_if_client.
    " which view is on: not bound, so not PUBLIC
    DATA step   TYPE i.

    METHODS view_display.
    METHODS on_event.
    METHODS model_load.
    METHODS model_fill
      IMPORTING
        model TYPE zcerp_cl_ewm_whm_sources=>ty_s_model.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_whm_app_wall IMPLEMENTATION.

  METHOD constructor.

    super->constructor( ).
    source_kind = source.

  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      " called from the monitor, it goes on with the monitor's data; started
      " on its own, it reads the start parameter (zcerp_cl_99_app)
      model_load( ).
      view_display( ).
      " the framework arms the timer whenever this app has the screen
      client->timer_set( event    = `TICK`
                         delay_ms = 20000
                         no_busy  = abap_true ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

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
            )->a( n = `class` v = `erpWork erpMonitor`
            )->a( n = `title`          v = client->_bind( title )
            )->a( n = `showNavButton`  b = client->check_app_prev_stack( )
            )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).

    DATA(actions) = page->ele( `headerContent` ).
    actions->tag( `Button`
        )->a( n = `icon`    v = `sap-icon://media-forward`
        )->a( n = `tooltip` v = `Next view`
        )->a( n = `press`   v = client->_event( `TICK` ) ).

    zcerp_cl_99_showcase=>apply_theme( page ).
    zcerp_cl_99_showcase=>journey( parent = page area = `EWM` app = `ZCERP_CL_EWM_WHM_APP_WALL` ).
    zcerp_cl_99_showcase=>source_link( parent = actions app = `ZCERP_CL_EWM_WHM_APP_WALL` ).
    DATA(catalog) = zcerp_cl_99_app_catalog=>apps( ).
    zcerp_cl_99_showcase=>hint( parent = page text = catalog[ class = `ZCERP_CL_EWM_WHM_APP_WALL` ]-example ).
    page->tag( n = `HTML` ns = `core` )->a( n = `content` v =
        `<div class="whInline" data-area="EWM" data-app="ZCERP_CL_EWM_WHM_APP"></div>` ).
    DATA(failure) = page->ele( `HBox`
        )->a( n = `visible`    v = client->_bind( failed )
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMargin` ).

    strip->set_output( client      = client
                       view        = failure
                       style_class = `sapUiSmallMarginEnd` ).
    failure->tag( `Button`
        )->a( n = `text`  v = `Continue with sample data`
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `press` v = client->_event( `DEMO` ) ).

    page->ele( `HBox`
        )->a( n = `items`          v = client->_bind( t_kpi )
        )->a( n = `justifyContent` v = `SpaceAround`
        )->a( n = `class`          v = `sapUiSmallMargin erpKpis`

        )->ele( `VBox`
            )->a( n = `alignItems` v = `Center`
            )->a( n = `wrap`       v = `Wrap`

            )->tag( `Label`
                )->a( n = `text` v = `{LABEL}`
            )->tag( `Title`
                )->a( n = `text`       v = `{VALUE}`
                )->a( n = `titleStyle` v = `H1` ).

    DATA(plan) = page->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginBeginEnd` ).

    " a picture: no zoom, no buttons, nothing to select
    z2ui5_cl_cci_floor_plan=>render(
        view          = plan
        items         = client->_bind( t_item )
        areas         = client->_bind( t_area )
        fitkeys       = client->_bind( fit )
        selectionmode = z2ui5_cl_cci_floor_plan=>cs_selection_mode-none
        showcontrols  = `false`
        zoomable      = `false`
        height        = `calc(100vh - 14rem)` ).

    plan->tag( `Text`
        )->a( n = `text`  v = client->_bind( legend )
        )->a( n = `class` v = `sapUiTinyMarginTop` ).

    " the screen of the device stays on while this view is shown - nobody
    " taps a wall screen
    z2ui5_cl_cci_wake_lock=>render( plan ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `TICK`.
        step = step + 1.
        model_load( ).
      WHEN `DEMO`.
        demo_begin( ).
        model_load( ).
    ENDCASE.

  ENDMETHOD.

  METHOD model_load.

    DATA(ls_model) = zcerp_cl_ewm_whm_sources=>load( ).
    strip->set( val  = ls_model-error
                type = z2ui5_cl_utk_msg_strip=>cs_type-error ).
    failed = strip->is_error( ).
    IF failed = abap_false.
      model_fill( ls_model ).
    ENDIF.

  ENDMETHOD.

  METHOD model_fill.

    DATA(lo_source) = model-source.
    DATA(lo_calc)   = model-calc.
    DATA(lo_advice) = model-advice.

    DATA(lt_area) = lo_source->read_areas( ).

    " the whole storage first, then hall by hall - and after every round
    " the next colouring
    DATA(lt_mode) = VALUE string_table( ( zcerp_cl_ewm_whm_plan=>cs_mode-fill )
                                        ( zcerp_cl_ewm_whm_plan=>cs_mode-old )
                                        ( zcerp_cl_ewm_whm_plan=>cs_mode-moves )
                                        ( zcerp_cl_ewm_whm_plan=>cs_mode-count ) ).
    DATA(lv_views) = lines( lt_area ) + 1.
    DATA(lv_view)  = step MOD lv_views.
    DATA(lv_mode)  = lt_mode[ ( step DIV lv_views ) MOD lines( lt_mode ) + 1 ].

    t_item = zcerp_cl_ewm_whm_plan=>items( lanes  = lo_calc->t_lane
                                          mode   = lv_mode
                                          advice = lo_advice ).
    t_area = zcerp_cl_ewm_whm_plan=>areas( areas = lt_area
                                          gates = lo_source->read_gates( ) ).

    DATA(lv_where) = `Entire warehouse`.
    CLEAR fit.
    IF lv_view > 0.
      DATA(ls_area) = lt_area[ lv_view ].
      lv_where = ls_area-title.
      fit = concat_lines_of( table = VALUE string_table( FOR ls_lane IN lo_calc->t_lane WHERE ( area = ls_area-area )
                                                         ( ls_lane-lane ) )
                             sep   = `,` ).
    ENDIF.

    DATA(lv_colour) = SWITCH string( lv_mode
                                     WHEN zcerp_cl_ewm_whm_plan=>cs_mode-old   THEN `Old stock`
                                     WHEN zcerp_cl_ewm_whm_plan=>cs_mode-moves THEN `Movements`
                                     WHEN zcerp_cl_ewm_whm_plan=>cs_mode-count THEN `Physical inventory`
                                     ELSE `Fill level` ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).
    title = |{ lv_where } - { lv_colour } - { ls_now-time TIME = ISO }|.

    legend = zcerp_cl_ewm_whm_plan=>legend( mode   = lv_mode
                                           advice = lo_advice ).

    DATA(ls_total) = lo_calc->s_total.
    t_kpi = VALUE #(
      ( label = `Stock`        value = zcerp_cl_ewm_whm_plan=>volume( ls_total-quantity ) )
      ( label = `Fill level`       value = zcerp_cl_ewm_whm_plan=>percent( ls_total-fill ) )
      ( label = `Free lanes`   value = |{ ls_total-lanes_free }| )
      ( label = `Old stock`     value = zcerp_cl_ewm_whm_plan=>percent( ls_total-old_share ) )
      ( label = `Quick Wins`     value = |{ ls_total-quick_wins }| )
      ( label = `Receipt today and tomorrow` value = zcerp_cl_ewm_whm_plan=>volume( VALUE #( lo_calc->t_plan[ days = 1 ]-quantity_in OPTIONAL ) ) ) ).

  ENDMETHOD.

ENDCLASS.
