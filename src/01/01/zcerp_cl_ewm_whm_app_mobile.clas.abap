"! <p class="shorttext synchronized" lang="en">Warehouse monitor - forklift screen</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_whm_app_mobile</em>
"!
"! The monitor for the terminal on a forklift: one field to scan or type a
"! lane into - the scan field of the custom controls
"! (z2ui5_cl_cci_scan_input), which keeps the focus -, and the answer in
"! large letters: what lies there, how full it is, what to watch out for,
"! and where the next package of that material goes. The plan below shows the lane and the proposed places.
"!
"! The data is the monitor's (<em>zcerp_cl_ewm_whm_sources</em>): the
"! system's, or with <em>?source=demo</em> the mock of business-api - the
"! source it was started with is set in every roundtrip
"! (zcerp_cl_99_app_source).
CLASS zcerp_cl_ewm_whm_app_mobile DEFINITION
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
      END OF ty_s_fact.

    DATA lane      TYPE string.
    DATA title     TYPE string.
    DATA subtitle  TYPE string.
    DATA fill      TYPE string.
    DATA state     TYPE string.
    DATA t_fact    TYPE STANDARD TABLE OF ty_s_fact WITH EMPTY KEY.
    DATA t_place   TYPE STANDARD TABLE OF ty_s_fact WITH EMPTY KEY.
    DATA t_item    TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.
    DATA t_area    TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.
    DATA selected  TYPE string.
    DATA highlight TYPE string.
    DATA fit       TYPE string.
    " the data could not be read: why, and the way to the sample
    DATA failed TYPE abap_bool.

    "! @parameter source | demo for the sample data of business-api; empty: the start parameter decides
    METHODS constructor
      IMPORTING
        source TYPE string OPTIONAL.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client TYPE REF TO z2ui5_if_client.

    METHODS view_display.
    METHODS on_event.
    METHODS model_load.
    METHODS model_fill
      IMPORTING
        model TYPE zcerp_cl_ewm_whm_sources=>ty_s_model.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_whm_app_mobile IMPLEMENTATION.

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
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `Forklift` icon = `sap-icon://shipping-status`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_WHM_APP_MOBILE` handheld = abap_true ).

    DATA(failure) = box->ele( `HBox`
        )->a( n = `visible`    v = client->_bind( failed )
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginBottom` ).

    strip->set_output( client      = client
                       view        = failure
                       style_class = `sapUiSmallMarginEnd` ).
    failure->tag( `Button`
        )->a( n = `text`  v = `Continue with sample data`
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `press` v = client->_event( `DEMO` ) ).

    " a scanner types the number and sends Enter; the field keeps the focus
    z2ui5_cl_cci_scan_input=>render(
        view          = box
        id            = `lane`
        value         = client->_bind( lane )
        placeholder   = `Scan or enter a lane`
        keepfocus     = `true`
        selectonfocus = `true`
        submit        = client->_event( `FIND` ) ).
    box->tag( `Title`
        )->a( n = `text`       v = client->_bind( title )
        )->a( n = `titleStyle` v = `H1`
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).
    box->tag( `Title`
        )->a( n = `text`       v = client->_bind( subtitle )
        )->a( n = `titleStyle` v = `H3`
        )->a( n = `wrapping`   v = `true` ).
    box->tag( `ObjectStatus`
        )->a( n = `text`  v = client->_bind( fill )
        )->a( n = `state` v = client->_bind( state )
        )->a( n = `class` v = `sapMObjectStatusLarge sapUiTinyMarginTop` ).

    box->ele( `List`
        )->a( n = `items` v = client->_bind( t_fact )
        )->a( n = `class` v = `sapUiSmallMarginTop`

        )->tag( `DisplayListItem`
            )->a( n = `label` v = `{LABEL}`
            )->a( n = `value` v = `{VALUE}` ).

    box->ele( `List`
        )->a( n = `items`      v = client->_bind( t_place )
        )->a( n = `headerText` v = `The next package of this material`
        )->a( n = `noDataText` v = `No proposal`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->tag( `DisplayListItem`
            )->a( n = `label` v = `{LABEL}`
            )->a( n = `value` v = `{VALUE}` ).

    " where it is: the lane and the proposed places, the rest dimmed
    z2ui5_cl_cci_floor_plan=>render(
        view          = box
        items         = client->_bind( t_item )
        areas         = client->_bind( t_area )
        selectedkeys  = client->_bind( selected )
        highlightkeys = client->_bind( highlight )
        fitkeys       = client->_bind( fit )
        selectionmode = z2ui5_cl_cci_floor_plan=>cs_selection_mode-none
        height        = `20rem` ).

    " the screen of the device stays on while this view is shown - nobody
    " taps a forklift terminal between two scans
    z2ui5_cl_cci_wake_lock=>render( box ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `FIND`.
        model_load( ).
        " ready for the next scan: the field keeps the focus and its text
        " is selected, so the next number replaces it
        client->follow_up_action( val   = z2ui5_if_client=>cs_event-set_focus
                                  t_arg = VALUE #( ( `lane` ) ( `0` ) ( `99` ) ) ).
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

    t_item = zcerp_cl_ewm_whm_plan=>items( lanes  = lo_calc->t_lane
                                          mode   = zcerp_cl_ewm_whm_plan=>cs_mode-fill
                                          advice = lo_advice ).
    t_area = zcerp_cl_ewm_whm_plan=>areas( areas = lo_source->read_areas( )
                                          gates = lo_source->read_gates( ) ).

    CLEAR: t_fact, t_place, subtitle, fill, selected, highlight, fit.
    state = `None`.

    lane = condense( lane ).
    IF lane IS INITIAL.
      title = `Ready`.
      RETURN.
    ENDIF.

    DATA(ls_lane) = VALUE #( lo_calc->t_lane[ lane = lane ] OPTIONAL ).
    IF ls_lane IS INITIAL.
      title = |Lane { lane } does not exist|.
      state = `Error`.
      RETURN.
    ENDIF.

    DATA(lv_note) = zcerp_cl_ewm_whm_plan=>note_of( ls_lane ).

    title    = |Lane { ls_lane-lane }|.
    subtitle = COND #( WHEN ls_lane-inactive = abap_true    THEN `Inactive - nothing is stored here`
                       WHEN ls_lane-taken_by IS NOT INITIAL THEN |Also occupied by lane { ls_lane-taken_by }|
                       WHEN ls_lane-hu_count = 0            THEN `Empty`
                       ELSE ls_lane-material_name ).
    fill     = COND #( WHEN ls_lane-hu_count > 0
                       THEN |{ zcerp_cl_ewm_whm_plan=>percent( ls_lane-fill ) } full - { ls_lane-hu_count } handling units| ).
    state    = COND #( WHEN ls_lane-locked = abap_true OR ls_lane-inactive = abap_true THEN `Error`
                       WHEN ls_lane-fill >= 1 THEN `Warning`
                       ELSE `Success` ).

    t_fact = VALUE #(
      ( label = `Still free`       value = zcerp_cl_ewm_whm_plan=>volume( nmax( val1 = ls_lane-capacity - ls_lane-quantity
                                                                             val2 = 0 ) ) )
      ( label = `Intended for`  value = COND #( WHEN ls_lane-target IS INITIAL
                                                           THEN `any material`
                                                           ELSE VALUE #( lo_calc->t_material[ material = ls_lane-target ]-name
                                                                         DEFAULT ls_lane-target ) ) )
      ( label = `Attention`         value = COND #( WHEN lv_note IS INITIAL THEN `-` ELSE lv_note ) )
      ( label = `Remark`       value = COND #( WHEN ls_lane-remark IS INITIAL THEN `-` ELSE ls_lane-remark ) )
      ( label = `Last physical inventory` value = COND #( WHEN ls_lane-last_count IS INITIAL
                                                           THEN `never`
                                                           ELSE zcerp_cl_ewm_whm_plan=>date( ls_lane-last_count ) ) ) ).

    selected  = ls_lane-lane.
    highlight = ls_lane-lane.
    fit       = ls_lane-lane.

    IF ls_lane-material IS INITIAL.
      RETURN.
    ENDIF.

    " where the next package of this material goes
    LOOP AT lo_advice->putaway( ls_lane-material ) INTO DATA(ls_place).
      INSERT VALUE #( label = |Lane { ls_place-lane }|
                      value = COND string( WHEN ls_place-reason = zcerp_cl_ewm_whm_advice=>cs_putaway-same
                                           THEN `already stored there, `
                                           ELSE `empty lane, ` ) &&
                              |{ zcerp_cl_ewm_whm_plan=>volume( ls_place-free ) } free| )
             INTO TABLE t_place.
      highlight = |{ highlight },{ ls_place-lane }|.
      fit       = |{ fit },{ ls_place-lane }|.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
