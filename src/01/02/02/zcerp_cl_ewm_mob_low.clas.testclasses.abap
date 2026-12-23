" The process "Count bin" under ABAP Unit: the warehouse is a test double
" of zcerp_if_ewm_mob_low_backend, business-api is never called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_mob_low_backend.

    TYPES:
      BEGIN OF ty_s_bin_stock,
        bin TYPE string.
        INCLUDE TYPE zcerp_if_ewm_mob_low_backend=>ty_s_stock.
    TYPES END OF ty_s_bin_stock.
    TYPES ty_t_bin_stock TYPE STANDARD TABLE OF ty_s_bin_stock WITH EMPTY KEY.

    DATA t_stock     TYPE ty_t_bin_stock.
    DATA t_item      TYPE zcerp_if_ewm_mob_pi_backend=>ty_t_item.
    DATA count_error TYPE abap_bool.
    DATA counts      TYPE i.
    DATA stock_reads TYPE i.
    DATA s_count     TYPE zcerp_if_ewm_mob_low_backend=>ty_s_count.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_low_backend~read_stock.

    stock_reads = stock_reads + 1.
    LOOP AT t_stock INTO DATA(ls_stock) WHERE bin = iv_bin.
      INSERT CORRESPONDING #( ls_stock ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_low_backend~read_items.

    LOOP AT t_item INTO DATA(ls_item) WHERE bin = iv_bin.
      INSERT ls_item INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_low_backend~count.

    counts  = counts + 1.
    s_count = is_count.
    IF count_error = abap_true.
      result-is_error = abap_true.
      INSERT `Bin is locked` INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    result-document = COND #( WHEN is_count-s_item IS INITIAL THEN `4000099` ELSE is_count-s_item-doc_number ).
    DELETE t_item WHERE doc_number = result-document.
    INSERT VALUE #( doc_number = result-document
                    item_no    = `1`
                    status     = zcerp_if_ewm_mob_pi_backend=>c_status-counted
                    bin        = is_count-bin
                    product    = is_count-product ) INTO TABLE t_item.

  ENDMETHOD.

ENDCLASS.


CLASS ltd_settings DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_settings.

    DATA procedure TYPE string.

ENDCLASS.


CLASS ltd_settings IMPLEMENTATION.

  METHOD z2ui5_if_mob_settings~get_profile.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    IF iv_name = `PI_PROCEDURE`.
      result = procedure.
    ENDIF.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_low DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend  TYPE REF TO ltd_backend.
    DATA mo_settings TYPE REF TO ltd_settings.
    DATA mo_zero     TYPE REF TO zcerp_cl_ewm_mob_low.
    DATA mo_low      TYPE REF TO zcerp_cl_ewm_mob_low.

    METHODS setup.

    METHODS step
      IMPORTING
        io_cut        TYPE REF TO zcerp_cl_ewm_mob_low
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

    METHODS describes_both FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS zero_takes_yes FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS product_only_when_needed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS zero_count_whole_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS low_count_active_item FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS counted_bin_not_again FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS backend_error_reported FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_low IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_stock = VALUE #( unit = `ST`
                                   ( bin = `A-01` product = `P-200` quantity = 3 )
                                   ( bin = `A-02` product = `P-100` quantity = 4 )
                                   ( bin = `A-02` product = `P-300` quantity = 5 ) ).
    mo_settings = NEW #( ).
    mo_zero = NEW #( iv_id       = zcerp_cl_ewm_mob_low=>c_id-zero
                     io_backend  = mo_backend
                     io_settings = mo_settings ).
    mo_low = NEW #( iv_id       = zcerp_cl_ewm_mob_low=>c_id-low
                    io_backend  = mo_backend
                    io_settings = mo_settings ).

  ENDMETHOD.

  METHOD step.

    LOOP AT io_cut->z2ui5_if_mob_process~get_steps( ) INTO result.
      IF result->describe( VALUE #( ) )-id = iv_id.
        RETURN.
      ENDIF.
    ENDLOOP.
    cl_abap_unit_assert=>fail( |No step { iv_id }| ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse  = `0001`
                      process    = `PI_ZERO`
                      attempt_id = `ATTEMPT1`
                      t_value    = it_value ).

  ENDMETHOD.

  METHOD describes_both.

    cl_abap_unit_assert=>assert_equals( act = mo_zero->z2ui5_if_mob_process~describe( )-id
                                        exp = `PI_ZERO` ).
    cl_abap_unit_assert=>assert_equals( act = mo_low->z2ui5_if_mob_process~describe( )-id
                                        exp = `PI_LOW` ).
    " zero stock asks for the count before the product
    DATA(lt_zero) = mo_zero->z2ui5_if_mob_process~get_steps( ).
    DATA(lt_low) = mo_low->z2ui5_if_mob_process~get_steps( ).
    cl_abap_unit_assert=>assert_equals( act = lt_zero[ 2 ]->describe( VALUE #( ) )-id
                                        exp = `COUNT` ).
    cl_abap_unit_assert=>assert_equals( act = lt_low[ 2 ]->describe( VALUE #( ) )-id
                                        exp = `PRODUCT` ).

  ENDMETHOD.

  METHOD zero_takes_yes.

    DATA(lo_step) = step( io_cut = mo_zero
                          iv_id  = `COUNT` ).
    DATA(ls_context) = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` ) ) ).
    DATA(ls_yes) = lo_step->on_token( is_token   = VALUE #( kind = `UNKNOWN` value = `y` )
                                      is_object  = VALUE #( object = `QUANTITY` )
                                      is_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( act = ls_yes-value
                                        exp = `0` ).
    DATA(ls_left) = lo_step->on_token( is_token   = VALUE #( kind = `QUANTITY` value = `2` )
                                       is_object  = VALUE #( object = `QUANTITY` )
                                       is_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( act = ls_left-value
                                        exp = `2` ).
    DATA(ls_bad) = lo_step->on_token( is_token   = VALUE #( kind = `UNKNOWN` value = `maybe` )
                                      is_object  = VALUE #( object = `QUANTITY` )
                                      is_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( act = ls_bad-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    " "yes" is no count for the low stock check
    cl_abap_unit_assert=>assert_equals( act = step( io_cut = mo_low
                                                    iv_id  = `COUNT` )->on_token(
                                                        is_token   = VALUE #( kind = `UNKNOWN` value = `Y` )
                                                        is_object  = VALUE #( object = `QUANTITY` )
                                                        is_context = ls_context )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).

  ENDMETHOD.

  METHOD product_only_when_needed.

    " one product on the bin: never asked
    cl_abap_unit_assert=>assert_false( step( io_cut = mo_low
                                             iv_id  = `PRODUCT` )->is_needed(
                                                 context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` ) ) ) ) ).
    " two: asked by the low stock check
    cl_abap_unit_assert=>assert_true( step( io_cut = mo_low
                                            iv_id  = `PRODUCT` )->is_needed(
                                                context( VALUE #( ( object = `SOURCE_BIN` value = `A-02` ) ) ) ) ).
    " ... by the zero stock check only when something is left
    DATA(lo_zero) = step( io_cut = mo_zero
                          iv_id  = `PRODUCT` ).
    cl_abap_unit_assert=>assert_false( lo_zero->is_needed( context( VALUE #( ( object = `SOURCE_BIN` value = `A-02` )
                                                                             ( object = `QUANTITY` value = `0` ) ) ) ) ).
    cl_abap_unit_assert=>assert_true( lo_zero->is_needed( context( VALUE #( ( object = `SOURCE_BIN` value = `A-02` )
                                                                            ( object = `QUANTITY` value = `1` ) ) ) ) ).
    " a product not on the bin is refused
    cl_abap_unit_assert=>assert_equals( act = lo_zero->on_token( is_token   = VALUE #( kind = `PRODUCT` value = `P-200` )
                                                                 is_object  = VALUE #( object = `PRODUCT` )
                                                                 is_context = context( VALUE #( ( object = `SOURCE_BIN` value = `A-02` ) ) ) )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).

  ENDMETHOD.

  METHOD zero_count_whole_bin.

    DATA(ls_result) = mo_zero->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-02` )
                                            ( object = `QUANTITY` value = `0` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_true( mo_backend->s_count-zero ).
    cl_abap_unit_assert=>assert_initial( mo_backend->s_count-product ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->s_count-procedure
                                        exp = `HL` ).
    cl_abap_unit_assert=>assert_initial( mo_backend->s_count-s_item ).

  ENDMETHOD.

  METHOD low_count_active_item.

    mo_settings->procedure = `PL`.
    mo_backend->t_item = VALUE #( ( doc_number = `4000001` item_no = `1` bin = `A-01` product = `P-200`
                                    status = zcerp_if_ewm_mob_pi_backend=>c_status-active ) ).
    DATA(ls_result) = mo_low->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                            ( object = `QUANTITY` value = `2` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->s_count-product
                                        exp = `P-200` ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->s_count-unit
                                        exp = `ST` ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->s_count-s_item-doc_number
                                        exp = `4000001` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Book`
                                                                                 value = `3` ] ) ) ).

  ENDMETHOD.

  METHOD counted_bin_not_again.

    DATA(ls_context) = context( VALUE #( ( object = `SOURCE_BIN` value = `A-01` )
                                         ( object = `QUANTITY` value = `2` ) ) ).
    mo_low->z2ui5_if_mob_process~post( ls_context ).
    DATA(ls_result) = mo_low->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->counts
                                        exp = 1 ).

  ENDMETHOD.

  METHOD backend_error_reported.

    mo_backend->count_error = abap_true.
    DATA(ls_result) = mo_low->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_BIN` value = `A-02` )
                                            ( object = `PRODUCT` value = `P-300` )
                                            ( object = `QUANTITY` value = `1` ) ) ) ).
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

    METHODS empty_bin_in_the_app FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS low_stock_in_the_app FOR TESTING RAISING z2ui5_cx_mob_error.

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

  METHOD empty_bin_in_the_app.

    open( `PI_ZERO` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
             iv_value = `01-01-03` ).
    DATA(ls_flow) = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-unknown
                             iv_value = `Y` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    post_ok( ).

  ENDMETHOD.

  METHOD low_stock_in_the_app.

    open( `PI_LOW` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
             iv_value = `01-01-01` ).
    " one product on the bin: it is not asked for
    DATA(ls_flow) = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-quantity
                             iv_value = `38` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    DATA(ls_post) = post_ok( ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_post-t_display[ label = `Book` value = `40` ] ) ) ).

  ENDMETHOD.

ENDCLASS.
