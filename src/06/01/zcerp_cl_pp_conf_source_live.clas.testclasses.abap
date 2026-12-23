" The live source of the confirmation under ABAP Unit: the flag of a final
" confirmation (ltcl_live), and the whole class against the mock of
" business-api - it proposes, posts and cancels on the sample orders of
" plant 1000 by the same calls as on a system (ltcl_mock).

CLASS ltcl_live DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS final_flags FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD final_flags.

    cl_abap_unit_assert=>assert_equals( exp = `X`
                                        act = zcerp_cl_pp_conf_source_live=>final_flag( abap_true ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_conf_source_live=>final_flag( abap_false ) ).

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pp_conf_source.

    METHODS setup.
    METHODS operation_get
      IMPORTING
        order         TYPE string
        operation     TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_conf_source=>ty_s_operation.

    METHODS order_with_operations FOR TESTING RAISING cx_static_check.
    METHODS proposal_open         FOR TESTING RAISING cx_static_check.
    METHODS proposal_first        FOR TESTING RAISING cx_static_check.
    METHODS confirm_partial       FOR TESTING RAISING cx_static_check.
    METHODS confirm_final         FOR TESTING RAISING cx_static_check.
    METHODS refusals              FOR TESTING RAISING cx_static_check.
    METHODS cancel_confirmation   FOR TESTING RAISING cx_static_check.
    METHODS reasons_of_plant      FOR TESTING RAISING cx_static_check.
    METHODS released_in_the_list  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pp_conf_source_live( ).

  ENDMETHOD.

  METHOD operation_get.

    mo_source->order_read( EXPORTING order      = order
                           IMPORTING operations = DATA(lt_operation) ).
    result = lt_operation[ operation = operation ].

  ENDMETHOD.

  METHOD order_with_operations.

    mo_source->order_read( EXPORTING order      = `000001000101`
                           IMPORTING header     = DATA(ls_order)
                                     operations = DATA(lt_operation)
                                     messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_true( ls_order-released ).
    cl_abap_unit_assert=>assert_equals( exp = `1000`
                                        act = ls_order-plant ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_operation ) ).
    " 35 good and 1 scrap on the first operation
    cl_abap_unit_assert=>assert_equals( exp = 35
                                        act = lt_operation[ 1 ]-yield ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_operation[ 1 ]-scrap ).

    " the confirmations without the cancellation - the cancelled one marked
    mo_source->confirmations_read( EXPORTING order         = `1000101`
                                   IMPORTING confirmations = DATA(lt_confirmation) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_confirmation ) ).
    cl_abap_unit_assert=>assert_true( lt_confirmation[ confirmation = `4713` counter = `2` ]-cancelled ).

    mo_source->order_read( EXPORTING order    = `999`
                           IMPORTING messages = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD proposal_open.

    " 50 planned, 35 good and 1 scrap confirmed: 14 are open
    mo_source->proposal_read( EXPORTING order     = `1000101`
                                        operation = `10`
                              IMPORTING entry     = DATA(ls_entry)
                                        messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `0010`
                                        act = ls_entry-operation ).
    cl_abap_unit_assert=>assert_equals( exp = 14
                                        act = ls_entry-yield ).
    cl_abap_unit_assert=>assert_true( ls_entry-final ).
    " set-up was done already
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_entry-setup ).
    cl_abap_unit_assert=>assert_equals( exp = 28
                                        act = ls_entry-machine ).
    cl_abap_unit_assert=>assert_equals( exp = 42
                                        act = ls_entry-labor ).
    cl_abap_unit_assert=>assert_equals( exp = `MIN`
                                        act = ls_entry-time_unit ).

    " a yield given: the times for that, not a final confirmation
    mo_source->proposal_read( EXPORTING order     = `1000101`
                                        operation = `0010`
                                        yield     = 4
                              IMPORTING entry     = ls_entry ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_entry-yield ).
    cl_abap_unit_assert=>assert_false( ls_entry-final ).
    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = ls_entry-machine ).

  ENDMETHOD.

  METHOD proposal_first.

    mo_source->proposal_read( EXPORTING order     = `1000104`
                                        operation = `0010`
                              IMPORTING entry     = DATA(ls_entry) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_entry-yield ).
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = ls_entry-setup ).

    mo_source->proposal_read( EXPORTING order     = `1000104`
                                        operation = `0099`
                              IMPORTING entry     = ls_entry
                                        messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( ls_entry ).

  ENDMETHOD.

  METHOD confirm_partial.

    mo_source->confirm( EXPORTING entry        = VALUE #( order = `1000101` operation = `0020`
                                                          yield = 10 scrap = 2 scrap_reason = `0001` )
                        IMPORTING confirmation = DATA(lv_confirmation)
                                  messages     = DATA(lt_message)
                                  is_error     = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `4712/2`
                                        act = lv_confirmation ).

    DATA(ls_operation) = operation_get( order     = `1000101`
                                        operation = `0020` ).
    cl_abap_unit_assert=>assert_equals( exp = 35
                                        act = ls_operation-yield ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_operation-scrap ).
    cl_abap_unit_assert=>assert_false( ls_operation-final ).

    " the newest first
    mo_source->confirmations_read( EXPORTING order         = `1000101`
                                   IMPORTING confirmations = DATA(lt_confirmation) ).
    cl_abap_unit_assert=>assert_equals( exp = `4712`
                                        act = lt_confirmation[ 1 ]-confirmation ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_confirmation[ 1 ]-counter ).

  ENDMETHOD.

  METHOD confirm_final.

    mo_source->confirm( EXPORTING entry    = VALUE #( order = `1000104` operation = `0010`
                                                      yield = 2 final = abap_true )
                        IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_true( operation_get( order     = `1000104`
                                                     operation = `0010` )-final ).

    " a finally confirmed operation takes no more
    mo_source->confirm( EXPORTING entry    = VALUE #( order = `1000104` operation = `0010` yield = 1 )
                        IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD refusals.

    " not released
    mo_source->confirm( EXPORTING entry    = VALUE #( order = `1000102` operation = `0010` yield = 1 )
                        IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    " technically completed
    mo_source->confirm( EXPORTING entry    = VALUE #( order = `1000105` operation = `0010` yield = 1 )
                        IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    " nothing to confirm
    mo_source->confirm( EXPORTING entry    = VALUE #( order = `1000101` operation = `0020` )
                        IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD cancel_confirmation.

    mo_source->cancel( EXPORTING confirmation = `4711`
                                 counter      = `2`
                       IMPORTING messages     = DATA(lt_message)
                                 is_error     = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " the 15 good and the 1 scrap of it no longer count
    DATA(ls_operation) = operation_get( order     = `1000101`
                                        operation = `0010` ).
    cl_abap_unit_assert=>assert_equals( exp = 20
                                        act = ls_operation-yield ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_operation-scrap ).

    " cancelled once is enough
    mo_source->cancel( EXPORTING confirmation = `4711`
                                 counter      = `2`
                       IMPORTING is_error     = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    mo_source->cancel( EXPORTING confirmation = `4711`
                                 counter      = `9`
                       IMPORTING is_error     = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD reasons_of_plant.

    mo_source->reasons_read( EXPORTING plant   = `1000`
                             IMPORTING reasons = DATA(lt_reason) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_reason ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0001`
                                        act = lt_reason[ 1 ]-reason ).
    cl_abap_unit_assert=>assert_equals( exp = `Material defect`
                                        act = lt_reason[ 1 ]-text ).

    mo_source->reasons_read( EXPORTING plant   = `9999`
                             IMPORTING reasons = lt_reason ).
    cl_abap_unit_assert=>assert_initial( lt_reason ).

  ENDMETHOD.

  METHOD released_in_the_list.

    " the list of orders and the confirmation share the sample orders: what
    " the list releases can be confirmed
    DATA(lo_orders) = CAST zcerp_if_pp_ord_source( NEW zcerp_cl_pp_ord_source_live( ) ).
    lo_orders->release( EXPORTING order    = `1000102`
                        IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->confirm( EXPORTING entry    = VALUE #( order = `1000102` operation = `0010` yield = 5 )
                        IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = operation_get( order     = `1000102`
                                                             operation = `0010` )-yield ).

  ENDMETHOD.

ENDCLASS.
