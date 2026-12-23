" The process "Create pick handling unit" under ABAP Unit: the warehouse is
" a test double of zcerp_if_ewm_mob_phu_backend, business-api is never
" called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_mob_phu_backend.

    DATA t_order      TYPE STANDARD TABLE OF zcerp_if_ewm_mob_phu_backend=>ty_s_order WITH EMPTY KEY.
    DATA t_assigned   TYPE string_table.
    DATA create_error TYPE abap_bool.
    DATA creates      TYPE i.
    DATA hu           TYPE string.
    DATA bin          TYPE string.
    DATA packaging    TYPE string.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_phu_backend~read_order.

    READ TABLE t_order INTO result WITH KEY order = iv_order.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Warehouse order { iv_order } not found|.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_phu_backend~read_assigned_orders.

    result = t_assigned.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_phu_backend~create_pick_hu.

    creates   = creates + 1.
    hu        = iv_hu.
    bin       = iv_bin.
    packaging = iv_packaging.
    IF create_error = abap_true.
      result-is_error = abap_true.
      INSERT `Handling unit exists already` INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    result-hu = COND #( WHEN iv_hu IS INITIAL THEN `900001` ELSE iv_hu ).
    LOOP AT t_order ASSIGNING FIELD-SYMBOL(<ls_order>) WHERE order = iv_order.
      LOOP AT <ls_order>-t_task ASSIGNING FIELD-SYMBOL(<ls_task>) WHERE dest_hu IS INITIAL.
        <ls_task>-dest_hu = result-hu.
      ENDLOOP.
      INSERT result-hu INTO TABLE <ls_order>-t_hu.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.


CLASS ltd_settings DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_settings.

ENDCLASS.


CLASS ltd_settings IMPLEMENTATION.

  METHOD z2ui5_if_mob_settings~get_profile.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    IF iv_process = `PICK_HU` AND iv_name = `PACKAGING`.
      result = `pk-tote`.
    ENDIF.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_phu DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO ltd_backend.
    DATA mo_cut     TYPE REF TO zcerp_cl_ewm_mob_phu.

    METHODS setup.

    METHODS step
      IMPORTING
        iv_id         TYPE string
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_step
      RAISING
        z2ui5_cx_mob_error.

    METHODS context
      IMPORTING
        iv_order      TYPE string OPTIONAL
        it_value      TYPE z2ui5_if_mob_types=>ty_t_value OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS describes_itself FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS order_from_resource FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS order_scanned_checked FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS new_hu_checked FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS creates_the_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS number_assigned FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repeated_post_no_second FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS backend_error_reported FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_phu IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_order = VALUE #(
        ( order = `2001` t_task = VALUE #( ( task = `1` source_bin = `A-01` dest_hu = `800006` ) ) t_hu = VALUE #( ( `800006` ) ) )
        ( order = `2002` t_task = VALUE #( ( task = `2` source_bin = `A-02` )
                                           ( task = `3` source_bin = `A-03` ) ) )
        ( order = `2003` status = `C` ) ).
    mo_backend->t_assigned = VALUE #( ( `2001` ) ( `2002` ) ).
    mo_cut = NEW #( io_backend  = mo_backend
                    io_settings = NEW ltd_settings( ) ).

  ENDMETHOD.

  METHOD step.

    LOOP AT mo_cut->z2ui5_if_mob_process~get_steps( ) INTO result.
      IF result->describe( VALUE #( ) )-id = iv_id.
        RETURN.
      ENDIF.
    ENDLOOP.
    cl_abap_unit_assert=>fail( |No step { iv_id }| ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse       = `0001`
                      process         = `PICK_HU`
                      resource        = `FORK1`
                      warehouse_order = iv_order
                      attempt_id      = `ATTEMPT1`
                      t_value         = it_value ).

  ENDMETHOD.

  METHOD describes_itself.

    cl_abap_unit_assert=>assert_equals( act = mo_cut->z2ui5_if_mob_process~describe( )-id
                                        exp = `PICK_HU` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->z2ui5_if_mob_proposal~get_proposal( iv_object  = `PACKAGING`
                                                                                            is_context = context( ) )-value
                                        exp = `PK-TOTE` ).

  ENDMETHOD.

  METHOD order_from_resource.

    " 2001 has its pick handling unit: the next one
    DATA(ls_context) = context( ).
    mo_cut->z2ui5_if_mob_process~fetch_work( CHANGING cs_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( act = ls_context-warehouse_order
                                        exp = `2002` ).
    cl_abap_unit_assert=>assert_false( step( `ORDER` )->is_needed( ls_context ) ).
    " without a resource: scanned
    ls_context = context( ).
    CLEAR ls_context-resource.
    mo_cut->z2ui5_if_mob_process~fetch_work( CHANGING cs_context = ls_context ).
    cl_abap_unit_assert=>assert_initial( ls_context-warehouse_order ).
    cl_abap_unit_assert=>assert_true( step( `ORDER` )->is_needed( ls_context ) ).

  ENDMETHOD.

  METHOD order_scanned_checked.

    DATA(lo_step) = step( `ORDER` ).
    cl_abap_unit_assert=>assert_equals( act = lo_step->on_token( is_token   = VALUE #( kind = `QUANTITY` value = `2002` )
                                                                 is_object  = VALUE #( object = `WAREHOUSE_ORDER` )
                                                                 is_context = context( ) )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-done ).
    cl_abap_unit_assert=>assert_equals( act = lo_step->on_token( is_token   = VALUE #( kind = `UNKNOWN` value = `2001` )
                                                                 is_object  = VALUE #( object = `WAREHOUSE_ORDER` )
                                                                 is_context = context( ) )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    cl_abap_unit_assert=>assert_equals( act = lo_step->on_token( is_token   = VALUE #( kind = `UNKNOWN` value = `2003` )
                                                                 is_object  = VALUE #( object = `WAREHOUSE_ORDER` )
                                                                 is_context = context( ) )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    cl_abap_unit_assert=>assert_equals( act = lo_step->on_token( is_token   = VALUE #( kind = `UNKNOWN` value = `9999` )
                                                                 is_object  = VALUE #( object = `WAREHOUSE_ORDER` )
                                                                 is_context = context( ) )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).

  ENDMETHOD.

  METHOD new_hu_checked.

    DATA(lo_step) = step( `NEW_HU` ).
    cl_abap_unit_assert=>assert_equals( act = lo_step->on_token( is_token   = VALUE #( kind = `HU` value = `800001` )
                                                                 is_object  = VALUE #( object = `DEST_HU` )
                                                                 is_context = context( iv_order = `2002` ) )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    cl_abap_unit_assert=>assert_equals( act = lo_step->on_token( is_token   = VALUE #( kind = `UNKNOWN` value = `*` )
                                                                 is_object  = VALUE #( object = `DEST_HU` )
                                                                 is_context = context( iv_order = `2002` ) )-value
                                        exp = `*` ).
    cl_abap_unit_assert=>assert_equals( act = lo_step->on_token( is_token   = VALUE #( kind = `UNKNOWN` value = `PICK 1` )
                                                                 is_object  = VALUE #( object = `DEST_HU` )
                                                                 is_context = context( iv_order = `2002` ) )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).

  ENDMETHOD.

  METHOD creates_the_hu.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( iv_order = `2002`
                                   it_value = VALUE #( ( object = `PACKAGING` value = `PK-TOTE` )
                                                       ( object = `DEST_HU` value = `900100` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->hu
                                        exp = `900100` ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->bin
                                        exp = `A-02` ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->packaging
                                        exp = `PK-TOTE` ).

  ENDMETHOD.

  METHOD number_assigned.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( it_value = VALUE #( ( object = `WAREHOUSE_ORDER` value = `2002` )
                                                       ( object = `PACKAGING` value = `PK-TOTE` )
                                                       ( object = `DEST_HU` value = `*` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_initial( mo_backend->hu ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ value = `900001` ] ) ) ).

  ENDMETHOD.

  METHOD repeated_post_no_second.

    DATA(ls_context) = context( iv_order = `2002`
                                it_value = VALUE #( ( object = `PACKAGING` value = `PK-TOTE` )
                                                    ( object = `DEST_HU` value = `*` ) ) ).
    mo_cut->z2ui5_if_mob_process~post( ls_context ).
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->creates
                                        exp = 1 ).

  ENDMETHOD.

  METHOD backend_error_reported.

    mo_backend->create_error = abap_true.
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( iv_order = `2002`
                                   it_value = VALUE #( ( object = `PACKAGING` value = `PK-TOTE` )
                                                       ( object = `DEST_HU` value = `800001` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_initial( ls_result-t_display ).

  ENDMETHOD.

ENDCLASS.


" One roundtrip after the other on the sample warehouse, as the worker goes
" through it in the app: the process as the host names it, driven by the
" flow with what is scanned, posting against the mock of business-api.
CLASS ltcl_session DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mi_process TYPE REF TO z2ui5_if_mob_process.
    DATA mo_flow    TYPE REF TO z2ui5_cl_mob_flow.
    DATA ms_context TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS setup.
    METHODS teardown.

    METHODS open
      IMPORTING
        iv_process  TYPE string
        iv_resource TYPE string OPTIONAL
      RAISING
        z2ui5_cx_mob_error.

    METHODS scan_ok
      IMPORTING
        iv_kind       TYPE string
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS post_ok
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS pick_hu_in_the_app FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_session IMPLEMENTATION.

  METHOD teardown.

    z2ui5_cl_mob_exit=>reset( ).

  ENDMETHOD.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD open.

    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).
    DATA(lo_registry) = NEW z2ui5_cl_mob_registry( li_host->get_processes( ) ).
    mi_process = lo_registry->get_process( iv_process ).
    mo_flow = NEW #( io_exit    = z2ui5_cl_mob_exit=>set_instance( )
                     io_process = mi_process
                     is_profile = lo_registry->get_info( iv_process )-s_default_profile ).
    ms_context = VALUE #( warehouse  = li_host->get_warehouse( )
                          process    = iv_process
                          resource   = iv_resource
                          attempt_id = iv_process ).
    mi_process->fetch_work( CHANGING cs_context = ms_context ).

  ENDMETHOD.

  METHOD scan_ok.

    result = mo_flow->scan( EXPORTING it_token   = VALUE #( ( element = 1
                                                              kind    = iv_kind
                                                              value   = iv_value
                                                              raw     = iv_value ) )
                            CHANGING  cs_context = ms_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                        act = result-status
                                        msg = |{ iv_value }: { result-message }| ).

  ENDMETHOD.

  METHOD post_ok.

    result = mi_process->post( ms_context ).
    cl_abap_unit_assert=>assert_false( act = result-is_error
                                       msg = concat_lines_of( table = result-t_message
                                                              sep   = ` ` ) ).

  ENDMETHOD.

  METHOD pick_hu_in_the_app.

    open( `PICK_HU` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-unknown
             iv_value = `2000000201` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-product
             iv_value = `PK-TOTE` ).
    DATA(ls_flow) = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-unknown
                             iv_value = `*` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    post_ok( ).
    " the order has its pick handling unit: not a second one
    DATA(ls_post) = mi_process->post( ms_context ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*already*`
                                         act = concat_lines_of( table = ls_post-t_message
                                                                sep   = ` ` ) ).

  ENDMETHOD.

ENDCLASS.
