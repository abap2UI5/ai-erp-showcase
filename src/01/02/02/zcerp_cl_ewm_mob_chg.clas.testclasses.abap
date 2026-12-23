" The process "Change stock type" under ABAP Unit: the warehouse is a test
" double of zcerp_if_ewm_mob_chg_backend, business-api is never called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_mob_chg_backend.

    TYPES:
      BEGIN OF ty_s_stock,
        bin TYPE string.
        INCLUDE TYPE zcerp_if_ewm_mob_chg_backend=>ty_s_item.
    TYPES END OF ty_s_stock.
    TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

    DATA t_stock      TYPE ty_t_stock.
    DATA change_error TYPE abap_bool.
    DATA changes      TYPE i.
    DATA quantity     TYPE zcerp_if_ewm_mob_chg_backend=>ty_quantity.
    DATA cat          TYPE string.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_chg_backend~read_items.

    LOOP AT t_stock INTO DATA(ls_stock) WHERE bin = iv_bin AND product = iv_product.
      INSERT CORRESPONDING #( ls_stock ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_chg_backend~read_hu_bin.

    READ TABLE t_stock INTO DATA(ls_stock) WITH KEY hu = iv_hu.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Handling unit { iv_hu } not found|.
    ENDIF.
    result = ls_stock-bin.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_chg_backend~change.

    changes  = changes + 1.
    quantity = iv_quantity.
    cat      = iv_cat.
    IF change_error = abap_true.
      result-is_error = abap_true.
      INSERT `Stock is locked` INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    READ TABLE t_stock ASSIGNING FIELD-SYMBOL(<ls_stock>) WITH KEY guid_stock = is_item-guid_stock.
    IF sy-subrc <> 0.
      result-is_error = abap_true.
      RETURN.
    ENDIF.
    <ls_stock>-quantity = <ls_stock>-quantity - iv_quantity.
    DATA(ls_new) = <ls_stock>.
    ls_new-quantity   = iv_quantity.
    ls_new-cat        = iv_cat.
    ls_new-guid_stock = `FF`.
    INSERT ls_new INTO TABLE t_stock.
    DELETE t_stock WHERE quantity <= 0.
    result-document = `4711`.

  ENDMETHOD.

ENDCLASS.


CLASS ltd_settings DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_settings.

    DATA stock_types TYPE string.

ENDCLASS.


CLASS ltd_settings IMPLEMENTATION.

  METHOD z2ui5_if_mob_settings~get_profile.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    IF iv_process = `STOCK_CHANGE` AND iv_name = `STOCK_TYPES`.
      result = stock_types.
    ENDIF.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_chg DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend  TYPE REF TO ltd_backend.
    DATA mo_settings TYPE REF TO ltd_settings.
    DATA mo_cut      TYPE REF TO zcerp_cl_ewm_mob_chg.

    METHODS setup.

    METHODS step
      IMPORTING
        iv_id         TYPE string
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_step
      RAISING
        z2ui5_cx_mob_error.

    METHODS token
      IMPORTING
        iv_step       TYPE string
        iv_value      TYPE string
        it_value      TYPE z2ui5_if_mob_types=>ty_t_value
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS context
      IMPORTING
        it_value      TYPE z2ui5_if_mob_types=>ty_t_value
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS describes_itself FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS product_needs_one_item FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS stock_type_checked FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS stock_types_set_up FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS changes_the_stock FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repeated_post_no_second FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS too_much_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS backend_error_reported FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_chg IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_stock = VALUE #( unit = `ST`
                                   ( bin = `A-01` product = `P-200` quantity = 60 cat = `F2` guid_stock = `01` )
                                   ( bin = `A-02` product = `P-100` quantity = 40 cat = `F2` guid_stock = `02` hu = `800001` )
                                   ( bin = `A-02` product = `P-100` quantity = 10 cat = `F2` guid_stock = `03` hu = `800002` ) ).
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

  METHOD token.

    result = step( iv_step )->on_token( is_token   = VALUE #( kind = `UNKNOWN` value = iv_value )
                                        is_object  = VALUE #( object = iv_step verify = abap_true )
                                        is_context = context( it_value ) ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse  = `0001`
                      process    = `STOCK_CHANGE`
                      attempt_id = `ATTEMPT1`
                      t_value    = it_value ).

  ENDMETHOD.

  METHOD describes_itself.

    DATA(ls_info) = mo_cut->z2ui5_if_mob_process~describe( ).
    cl_abap_unit_assert=>assert_equals( act = ls_info-id
                                        exp = `STOCK_CHANGE` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->z2ui5_if_mob_process~get_steps( ) )
                                        exp = 5 ).
    cl_abap_unit_assert=>assert_false( step( `SOURCE_HU` )->is_needed(
                                           context( VALUE #( ( object = `PRODUCT` value = `P-200` ) ) ) ) ).

  ENDMETHOD.

  METHOD product_needs_one_item.

    cl_abap_unit_assert=>assert_equals(
        act = token( iv_step  = `PRODUCT`
                     iv_value = `P-200`
                     it_value = VALUE #( ( object = `SOURCE_BIN` value = `A-01` ) ) )-status
        exp = z2ui5_if_mob_types=>c_step_status-done ).
    " two handling units
    cl_abap_unit_assert=>assert_equals(
        act = token( iv_step  = `PRODUCT`
                     iv_value = `P-100`
                     it_value = VALUE #( ( object = `SOURCE_BIN` value = `A-02` ) ) )-status
        exp = z2ui5_if_mob_types=>c_step_status-error ).
    " one of them scanned first
    cl_abap_unit_assert=>assert_equals(
        act = token( iv_step  = `PRODUCT`
                     iv_value = `P-100`
                     it_value = VALUE #( ( object = `SOURCE_BIN` value = `A-02` )
                                         ( object = `SOURCE_HU` value = `800002` ) ) )-status
        exp = z2ui5_if_mob_types=>c_step_status-done ).
    DATA(ls_proposal) = mo_cut->z2ui5_if_mob_proposal~get_proposal(
                            iv_object  = `QUANTITY`
                            is_context = context( VALUE #( ( object = `SOURCE_BIN` value = `A-02` )
                                                           ( object = `SOURCE_HU` value = `800002` )
                                                           ( object = `PRODUCT` value = `P-100` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_proposal-value
                                        exp = `10` ).

  ENDMETHOD.

  METHOD stock_type_checked.

    DATA(lt_value) = VALUE z2ui5_if_mob_types=>ty_t_value( ( object = `SOURCE_BIN` value = `A-01` )
                                                              ( object = `PRODUCT` value = `P-200` ) ).
    cl_abap_unit_assert=>assert_equals( act = token( iv_step  = `STOCK_TYPE`
                                                     iv_value = `b6`
                                                     it_value = lt_value )-value
                                        exp = `B6` ).
    " the stock type it has already
    cl_abap_unit_assert=>assert_equals( act = token( iv_step  = `STOCK_TYPE`
                                                     iv_value = `F2`
                                                     it_value = lt_value )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    cl_abap_unit_assert=>assert_equals( act = token( iv_step  = `STOCK_TYPE`
                                                     iv_value = `XX`
                                                     it_value = lt_value )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    cl_abap_unit_assert=>assert_char_cp( act = step( `STOCK_TYPE` )->describe( context( lt_value ) )-instruction
                                         exp = `*F2, Q4, B6*now F2*` ).

  ENDMETHOD.

  METHOD stock_types_set_up.

    mo_settings->stock_types = `F2, Q1`.
    DATA(lt_value) = VALUE z2ui5_if_mob_types=>ty_t_value( ( object = `SOURCE_BIN` value = `A-01` )
                                                              ( object = `PRODUCT` value = `P-200` ) ).
    cl_abap_unit_assert=>assert_equals( act = token( iv_step  = `STOCK_TYPE`
                                                     iv_value = `Q1`
                                                     it_value = lt_value )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-done ).
    cl_abap_unit_assert=>assert_equals( act = token( iv_step  = `STOCK_TYPE`
                                                     iv_value = `B6`
                                                     it_value = lt_value )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).

  ENDMETHOD.

  METHOD changes_the_stock.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                            ( object = `PRODUCT` value = `P-200` )
                                            ( object = `QUANTITY` value = `15` unit = `ST` )
                                            ( object = `STOCK_TYPE` value = `B6` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->quantity
                                        exp = 15 ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->cat
                                        exp = `B6` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Document`
                                                                                 value = `4711` ] ) ) ).

  ENDMETHOD.

  METHOD repeated_post_no_second.

    DATA(ls_context) = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                         ( object = `PRODUCT` value = `P-200` )
                                         ( object = `QUANTITY` value = `60` )
                                         ( object = `STOCK_TYPE` value = `Q4` ) ) ).
    mo_cut->z2ui5_if_mob_process~post( ls_context ).
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->changes
                                        exp = 1 ).

  ENDMETHOD.

  METHOD too_much_refused.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                            ( object = `PRODUCT` value = `P-200` )
                                            ( object = `QUANTITY` value = `61` )
                                            ( object = `STOCK_TYPE` value = `Q4` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->changes
                                        exp = 0 ).

  ENDMETHOD.

  METHOD backend_error_reported.

    mo_backend->change_error = abap_true.
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                            ( object = `PRODUCT` value = `P-200` )
                                            ( object = `QUANTITY` value = `1` )
                                            ( object = `STOCK_TYPE` value = `Q4` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_message[ table_line = `Stock is locked` ] ) ) ).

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

    METHODS stock_changed_in_the_app FOR TESTING RAISING z2ui5_cx_mob_error.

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

  METHOD stock_changed_in_the_app.

    open( `STOCK_CHANGE` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
             iv_value = `01-01-04` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-product
             iv_value = `P-200` ).
    " less than on the bin: the flow asks whether that is meant
    DATA(ls_ask) = mo_flow->scan( EXPORTING it_token   = VALUE #( ( element = 1
                                                                kind    = z2ui5_if_mob_types=>c_kind-quantity
                                                                value   = `15`
                                                                raw     = `15` ) )
                                  CHANGING  cs_context = ms_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-question
                                        act = ls_ask-status ).
    mo_flow->answer( EXPORTING iv_confirmed = abap_true
                     CHANGING  cs_context   = ms_context ).
    DATA(ls_flow) = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-unknown
                             iv_value = `B6` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    post_ok( ).

  ENDMETHOD.

ENDCLASS.
