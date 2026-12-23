" The process "Physical inventory count" under ABAP Unit: a test double
" stands in for the warehouse and counts like EWM - a counted item gets the
" status COUN. The scans run through z2ui5_cl_mob_flow with the default profile
" of the process, as the app runs them.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_mob_pi_backend.

    " the document items of the warehouse
    DATA t_item  TYPE zcerp_if_ewm_mob_pi_backend=>ty_t_item.
    " what was counted, in the order of the calls
    DATA t_count TYPE zcerp_if_ewm_mob_pi_backend=>ty_t_item.
    DATA t_what  TYPE STANDARD TABLE OF zcerp_if_ewm_mob_pi_backend=>ty_s_count WITH EMPTY KEY.
    DATA reads   TYPE i.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_pi_backend~read_items.
    reads = reads + 1.
    LOOP AT t_item INTO DATA(ls_item) WHERE bin = iv_bin.
      INSERT ls_item INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_pi_backend~enter_count.
    INSERT is_item INTO TABLE t_count.
    INSERT is_count INTO TABLE t_what.
    LOOP AT t_item ASSIGNING FIELD-SYMBOL(<ls_item>) WHERE doc_number = is_item-doc_number
                                                       AND item_no    = is_item-item_no.
      <ls_item>-status = zcerp_if_ewm_mob_pi_backend=>c_status-counted.
    ENDLOOP.
    INSERT |Counted in warehouse { iv_warehouse }| INTO TABLE result-t_message.
  ENDMETHOD.

ENDCLASS.


CLASS ltcl_pi_count DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO ltd_backend.
    DATA mo_process TYPE REF TO zcerp_cl_ewm_mob_pi_count.
    DATA mo_flow    TYPE REF TO z2ui5_cl_mob_flow.
    DATA ms_context TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS setup RAISING z2ui5_cx_mob_error.
    METHODS teardown.

    " one scan of one value through the flow
    METHODS scan
      IMPORTING
        iv_kind       TYPE string
        iv_value      TYPE string
        iv_unit       TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS describe FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS count_product FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS count_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hu_not_before_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_open_count_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS counted_not_counted_twice FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS bin_read_once FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_pi_count IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_item = VALUE #(
        ( doc_number = `100` doc_year = `2026` item_no = `1` status = `ACTI` bin = `A-01` product = `4711` )
        ( doc_number = `100` doc_year = `2026` item_no = `2` status = `ACTI` bin = `A-02` )
        ( doc_number = `101` doc_year = `2026` item_no = `1` status = `COUN` bin = `A-03` )
        ( doc_number = `102` doc_year = `2026` item_no = `1` status = `INAC` bin = `A-04` ) ).
    mo_process = NEW #( mo_backend ).
    mo_flow = NEW #( io_process = mo_process
                     is_profile = mo_process->z2ui5_if_mob_process~describe( )-s_default_profile
                     io_exit    = z2ui5_cl_mob_exit=>set_instance( ) ).
    ms_context = VALUE #( warehouse  = `0001`
                          process    = `PI_COUNT`
                          attempt_id = `A1` ).

  ENDMETHOD.

  METHOD teardown.

    z2ui5_cl_mob_exit=>reset( ).

  ENDMETHOD.

  METHOD scan.

    result = mo_flow->scan( EXPORTING it_token   = VALUE #( ( element = 1
                                                              kind    = iv_kind
                                                              value   = iv_value
                                                              unit    = iv_unit
                                                              raw     = iv_value ) )
                            CHANGING  cs_context = ms_context ).

  ENDMETHOD.

  METHOD describe.

    DATA(ls_info) = mo_process->z2ui5_if_mob_process~describe( ).
    cl_abap_unit_assert=>assert_equals( exp = `PI_COUNT`
                                        act = ls_info-id ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_process_kind-posting
                                        act = ls_info-kind ).
    cl_abap_unit_assert=>assert_false( ls_info-needs_resource ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( mo_process->z2ui5_if_mob_process~get_steps( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Scan the bin to count`
                                        act = mo_flow->current_step( ms_context )-instruction ).

  ENDMETHOD.

  METHOD count_product.

    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                        act = scan( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
                                                             iv_value = `A-01` )-status ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                        act = scan( iv_kind  = z2ui5_if_mob_types=>c_kind-product
                                                             iv_value = `0000004711` )-status ).
    DATA(ls_flow) = scan( iv_kind  = z2ui5_if_mob_types=>c_kind-quantity
                          iv_value = `7`
                          iv_unit  = `ST` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).

    DATA(ls_post) = mo_process->z2ui5_if_mob_process~post( ms_context ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).

    " the item of the product, with what was counted
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( mo_backend->t_count ) ).
    cl_abap_unit_assert=>assert_equals( exp = `100`
                                        act = mo_backend->t_count[ 1 ]-doc_number ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = mo_backend->t_count[ 1 ]-item_no ).
    DATA(ls_what) = mo_backend->t_what[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `7`
                                        act = ls_what-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `ST`
                                        act = ls_what-unit ).
    cl_abap_unit_assert=>assert_initial( ls_what-hu ).

    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-bin
                                        act = ls_post-t_display[ link_value = `A-01` ]-link_kind ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_post-t_message[ table_line = `Counted: document 100 item 1` ] ) ) ).

  ENDMETHOD.

  METHOD count_hu.

    scan( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
          iv_value = `A-02` ).
    " the handling unit is offered while the product is asked for, and
    " makes product and quantity unnecessary
    DATA(ls_flow) = scan( iv_kind  = z2ui5_if_mob_types=>c_kind-hu
                          iv_value = `1234` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                        act = ls_flow-status ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).

    DATA(ls_post) = mo_process->z2ui5_if_mob_process~post( ms_context ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    " the item of the whole bin
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = mo_backend->t_count[ 1 ]-item_no ).
    cl_abap_unit_assert=>assert_equals( exp = `1234`
                                        act = mo_backend->t_what[ 1 ]-hu ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-hu
                                        act = ls_post-t_display[ link_value = `1234` ]-link_kind ).

  ENDMETHOD.

  METHOD hu_not_before_bin.

    DATA(ls_flow) = scan( iv_kind  = z2ui5_if_mob_types=>c_kind-hu
                          iv_value = `1234` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = ls_flow-status ).
    cl_abap_unit_assert=>assert_initial( ms_context-t_value ).

  ENDMETHOD.

  METHOD no_open_count_refused.

    " a bin no document names, one already counted, one not activated
    DATA(lt_bin) = VALUE string_table( ( `Z-99` ) ( `A-03` ) ( `A-04` ) ).
    LOOP AT lt_bin INTO DATA(lv_bin).
      DATA(ls_flow) = scan( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
                            iv_value = lv_bin ).
      cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                          act = ls_flow-status ).
      cl_abap_unit_assert=>assert_equals( exp = `No open count for this bin`
                                          act = ls_flow-message ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_initial( ms_context-t_value ).

  ENDMETHOD.

  METHOD counted_not_counted_twice.

    scan( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
          iv_value = `A-01` ).
    scan( iv_kind  = z2ui5_if_mob_types=>c_kind-product
          iv_value = `4711` ).
    scan( iv_kind  = z2ui5_if_mob_types=>c_kind-quantity
          iv_value = `7` ).

    mo_process->z2ui5_if_mob_process~post( ms_context ).
    " the same work again - a repeated roundtrip, a new process instance
    DATA(ls_again) = NEW zcerp_cl_ewm_mob_pi_count( mo_backend )->z2ui5_if_mob_process~post( ms_context ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( mo_backend->t_count ) ).
    cl_abap_unit_assert=>assert_false( ls_again-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `Document 100 item 1 is already counted - not counted again`
                                        act = ls_again-t_message[ 1 ] ).

  ENDMETHOD.

  METHOD bin_read_once.

    " the same bin twice in one roundtrip: one read
    scan( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
          iv_value = `A-03` ).
    scan( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
          iv_value = `A-03` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->reads ).

  ENDMETHOD.

ENDCLASS.
