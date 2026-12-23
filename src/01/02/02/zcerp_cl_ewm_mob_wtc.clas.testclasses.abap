" The process "Create warehouse task" under ABAP Unit: the warehouse is a
" test double of zcerp_if_ewm_mob_wtc_backend, business-api is never called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_mob_wtc_backend.

    TYPES:
      BEGIN OF ty_s_stock,
        bin TYPE string.
        INCLUDE TYPE zcerp_if_ewm_mob_wtc_backend=>ty_s_item.
    TYPES END OF ty_s_stock.
    TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_hu,
        hu  TYPE string,
        bin TYPE string,
      END OF ty_s_hu.
    TYPES ty_t_hu TYPE STANDARD TABLE OF ty_s_hu WITH EMPTY KEY.

    DATA t_stock    TYPE ty_t_stock.
    DATA t_hu       TYPE ty_t_hu.
    DATA t_task     TYPE string_table.
    DATA move_error TYPE abap_bool.
    " what was asked
    DATA reads      TYPE i.
    DATA moves      TYPE i.
    DATA s_move     TYPE zcerp_if_ewm_mob_wtc_backend=>ty_s_move.
    DATA process_type TYPE string.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_wtc_backend~read_items.

    reads = reads + 1.
    LOOP AT t_stock INTO DATA(ls_stock) WHERE bin = iv_bin AND product = iv_product.
      INSERT CORRESPONDING #( ls_stock ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_wtc_backend~read_hu_bin.

    READ TABLE t_hu INTO DATA(ls_hu) WITH KEY hu = iv_hu.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Handling unit { iv_hu } not found|.
    ENDIF.
    result = ls_hu-bin.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_wtc_backend~read_open_tasks.

    result = t_task.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_wtc_backend~move_hu.

    moves = moves + 1.
    process_type = iv_process_type.
    IF move_error = abap_true.
      result-is_error = abap_true.
      INSERT `Bin is blocked` INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    LOOP AT t_hu ASSIGNING FIELD-SYMBOL(<ls_hu>) WHERE hu = iv_hu.
      <ls_hu>-bin = iv_dest_bin.
    ENDLOOP.
    result-task = `100000001`.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_wtc_backend~move_product.

    moves  = moves + 1.
    s_move = is_move.
    IF move_error = abap_true.
      result-is_error = abap_true.
      INSERT `Bin is blocked` INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    LOOP AT t_stock ASSIGNING FIELD-SYMBOL(<ls_stock>)
         WHERE bin = is_move-source_bin AND product = is_move-product AND hu IS INITIAL.
      <ls_stock>-quantity = <ls_stock>-quantity - is_move-quantity.
    ENDLOOP.
    DELETE t_stock WHERE quantity <= 0.
    result-task = `100000002`.

  ENDMETHOD.

ENDCLASS.


CLASS ltd_settings DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_settings.

    DATA process_type TYPE string VALUE `9999`.

ENDCLASS.


CLASS ltd_settings IMPLEMENTATION.

  METHOD z2ui5_if_mob_settings~get_profile.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    IF iv_warehouse = `0001` AND iv_process = `WT_CREATE`
        AND iv_name = z2ui5_if_mob_settings=>c_parameter-process_type.
      result = process_type.
    ENDIF.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_wtc DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend  TYPE REF TO ltd_backend.
    DATA mo_settings TYPE REF TO ltd_settings.
    DATA mo_cut      TYPE REF TO zcerp_cl_ewm_mob_wtc.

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
        it_value      TYPE z2ui5_if_mob_types=>ty_t_value
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS describes_itself FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hu_or_product_needed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hu_must_be_on_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS product_must_be_loose FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS quantity_proposed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS moves_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS moves_product FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repeated_post_no_second_task FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS same_bin_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_process_type_no_post FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS backend_error_reported FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS open_task_no_move FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_wtc IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_stock = VALUE #( ( bin = `A-01` product = `P-200` quantity = 60 unit = `ST` cat = `F2` )
                                   ( bin = `A-01` product = `P-100` quantity = 40 unit = `ST` cat = `F2` hu = `800001` )
                                   ( bin = `A-02` product = `C-200` quantity = 5 unit = `ST` batch = `B1` )
                                   ( bin = `A-02` product = `C-200` quantity = 7 unit = `ST` batch = `B2` ) ).
    mo_backend->t_hu = VALUE #( ( hu = `800001` bin = `A-01` ) ).
    mo_settings = NEW #( ).
    mo_cut = NEW #( io_backend  = mo_backend
                    io_settings = mo_settings ).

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

    result = VALUE #( warehouse  = `0001`
                      process    = `WT_CREATE`
                      attempt_id = `ATTEMPT1`
                      t_value    = it_value ).

  ENDMETHOD.

  METHOD describes_itself.

    DATA(ls_info) = mo_cut->z2ui5_if_mob_process~describe( ).
    cl_abap_unit_assert=>assert_equals( act = ls_info-id
                                        exp = `WT_CREATE` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->z2ui5_if_mob_process~get_steps( ) )
                                        exp = 5 ).
    cl_abap_unit_assert=>assert_true( ls_info-s_default_profile-t_step[ step = `PRODUCT` ]-ahead ).

  ENDMETHOD.

  METHOD hu_or_product_needed.

    DATA(ls_hu) = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                    ( object = `SOURCE_HU` value = `800001` ) ) ).
    DATA(ls_product) = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                         ( object = `PRODUCT` value = `P-200` ) ) ).
    cl_abap_unit_assert=>assert_false( step( `PRODUCT` )->is_needed( ls_hu ) ).
    cl_abap_unit_assert=>assert_false( step( `SOURCE_HU` )->is_needed( ls_product ) ).
    cl_abap_unit_assert=>assert_true( step( `PRODUCT` )->is_needed( context( VALUE #( ) ) ) ).
    " a handling unit moves as a whole: no quantity
    cl_abap_unit_assert=>assert_false( step( `QUANTITY` )->is_needed( ls_hu ) ).

  ENDMETHOD.

  METHOD hu_must_be_on_bin.

    DATA(lo_step) = step( `SOURCE_HU` ).
    DATA(ls_ok) = lo_step->on_token( is_token   = VALUE #( kind = `HU` value = `800001` )
                                     is_object  = VALUE #( object = `SOURCE_HU` verify = abap_true )
                                     is_context = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_ok-status
                                        exp = z2ui5_if_mob_types=>c_step_status-done ).
    DATA(ls_wrong) = lo_step->on_token( is_token   = VALUE #( kind = `HU` value = `800001` )
                                        is_object  = VALUE #( object = `SOURCE_HU` verify = abap_true )
                                        is_context = context( VALUE #( ( object = `SOURCE_BIN` value = `A-02` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_wrong-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    DATA(ls_unknown) = lo_step->on_token( is_token   = VALUE #( kind = `HU` value = `999` )
                                          is_object  = VALUE #( object = `SOURCE_HU` verify = abap_true )
                                          is_context = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_unknown-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).

  ENDMETHOD.

  METHOD product_must_be_loose.

    DATA(lo_step) = step( `PRODUCT` ).
    DATA(ls_bin) = VALUE z2ui5_if_mob_types=>ty_s_profile_object( object = `PRODUCT` verify = abap_true ).
    cl_abap_unit_assert=>assert_equals(
        act = lo_step->on_token( is_token   = VALUE #( kind = `PRODUCT` value = `P-200` )
                                 is_object  = ls_bin
                                 is_context = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` ) ) ) )-status
        exp = z2ui5_if_mob_types=>c_step_status-done ).
    " packed in a handling unit only
    cl_abap_unit_assert=>assert_equals(
        act = lo_step->on_token( is_token   = VALUE #( kind = `PRODUCT` value = `P-100` )
                                 is_object  = ls_bin
                                 is_context = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` ) ) ) )-status
        exp = z2ui5_if_mob_types=>c_step_status-error ).
    " two batches
    cl_abap_unit_assert=>assert_equals(
        act = lo_step->on_token( is_token   = VALUE #( kind = `PRODUCT` value = `C-200` )
                                 is_object  = ls_bin
                                 is_context = context( VALUE #( ( object = `SOURCE_BIN` value = `A-02` ) ) ) )-status
        exp = z2ui5_if_mob_types=>c_step_status-error ).

  ENDMETHOD.

  METHOD quantity_proposed.

    DATA(ls_proposal) = mo_cut->z2ui5_if_mob_proposal~get_proposal(
                            iv_object  = `QUANTITY`
                            is_context = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                                           ( object = `PRODUCT` value = `P-200` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_proposal-value
                                        exp = `60` ).
    cl_abap_unit_assert=>assert_equals( act = ls_proposal-unit
                                        exp = `ST` ).
    " read once per roundtrip
    mo_cut->z2ui5_if_mob_proposal~get_proposal(
        iv_object  = `QUANTITY`
        is_context = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                       ( object = `PRODUCT` value = `P-200` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->reads
                                        exp = 1 ).

  ENDMETHOD.

  METHOD moves_hu.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                            ( object = `SOURCE_HU` value = `800001` )
                                            ( object = `DEST_BIN` value = `B-01` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->process_type
                                        exp = `9999` ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->t_hu[ 1 ]-bin
                                        exp = `B-01` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Warehouse task`
                                                                                 value = `100000001` ] ) ) ).

  ENDMETHOD.

  METHOD moves_product.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                            ( object = `PRODUCT` value = `P-200` )
                                            ( object = `QUANTITY` value = `20` unit = `ST` )
                                            ( object = `DEST_BIN` value = `B-01` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->s_move-quantity
                                        exp = 20 ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->s_move-dest_bin
                                        exp = `B-01` ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->s_move-process_type
                                        exp = `9999` ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->t_stock[ product = `P-200` ]-quantity
                                        exp = 40 ).

  ENDMETHOD.

  METHOD repeated_post_no_second_task.

    DATA(ls_context) = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                         ( object = `PRODUCT` value = `P-200` )
                                         ( object = `QUANTITY` value = `60` unit = `ST` )
                                         ( object = `DEST_BIN` value = `B-01` ) ) ).
    mo_cut->z2ui5_if_mob_process~post( ls_context ).
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->moves
                                        exp = 1 ).

    " a handling unit on the destination already: a message, no task
    DATA(ls_hu) = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                    ( object = `SOURCE_HU` value = `800001` )
                                    ( object = `DEST_BIN` value = `B-01` ) ) ).
    mo_cut->z2ui5_if_mob_process~post( ls_hu ).
    ls_result = mo_cut->z2ui5_if_mob_process~post( ls_hu ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->moves
                                        exp = 2 ).

  ENDMETHOD.

  METHOD same_bin_refused.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                            ( object = `SOURCE_HU` value = `800001` )
                                            ( object = `DEST_BIN` value = `a-01` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->moves
                                        exp = 0 ).

  ENDMETHOD.

  METHOD no_process_type_no_post.

    CLEAR mo_settings->process_type.
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                            ( object = `SOURCE_HU` value = `800001` )
                                            ( object = `DEST_BIN` value = `B-01` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->moves
                                        exp = 0 ).

  ENDMETHOD.

  METHOD open_task_no_move.

    mo_backend->t_task = VALUE #( ( `3000003` ) ).
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                            ( object = `SOURCE_HU` value = `800001` )
                                            ( object = `DEST_BIN` value = `B-01` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->moves
                                        exp = 0 ).

  ENDMETHOD.

  METHOD backend_error_reported.

    mo_backend->move_error = abap_true.
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                            ( object = `PRODUCT` value = `P-200` )
                                            ( object = `QUANTITY` value = `5` )
                                            ( object = `DEST_BIN` value = `B-01` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_message[ table_line = `Bin is blocked` ] ) ) ).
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

    METHODS product_moved_in_the_app FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hu_moved_in_the_app FOR TESTING RAISING z2ui5_cx_mob_error.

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

  METHOD product_moved_in_the_app.

    open( `WT_CREATE` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
             iv_value = `01-01-04` ).
    " the product while the handling unit is asked for: scanned ahead
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-product
             iv_value = `P-200` ).
    " less than on the bin: the flow asks whether that is meant
    DATA(ls_ask) = mo_flow->scan( EXPORTING it_token   = VALUE #( ( element = 1
                                                                kind    = z2ui5_if_mob_types=>c_kind-quantity
                                                                value   = `20`
                                                                raw     = `20` ) )
                                  CHANGING  cs_context = ms_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-question
                                        act = ls_ask-status ).
    mo_flow->answer( EXPORTING iv_confirmed = abap_true
                     CHANGING  cs_context   = ms_context ).
    DATA(ls_flow) = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
                             iv_value = `02-01-03` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    post_ok( ).
    DATA(lt_item) = NEW zcerp_cl_ewm_mob_wtc_backend( )->zcerp_if_ewm_mob_wtc_backend~read_items( iv_warehouse = ms_context-warehouse
                                                                                                 iv_bin       = `02-01-03`
                                                                                                 iv_product   = `P-200` ).
    cl_abap_unit_assert=>assert_not_initial( lt_item ).

  ENDMETHOD.

  METHOD hu_moved_in_the_app.

    open( `WT_CREATE` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
             iv_value = `01-01-02` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-hu
             iv_value = `800002` ).
    DATA(ls_flow) = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
                             iv_value = `02-01-03` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    post_ok( ).

  ENDMETHOD.

ENDCLASS.
