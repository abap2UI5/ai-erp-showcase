" The process "Kanban" against the mock of business-api: the containers of
" plant 1000 - 10002 in use, 10003 empty, 10001 full, 10011 in process.

CLASS ltcl_process DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS setup.

    METHODS scan
      IMPORTING
        io_process    TYPE REF TO zcerp_cl_wm_mob_kan
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS context
      IMPORTING
        iv_kanban     TYPE string
        iv_quantity   TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS empty_triggers_replenishment FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS empty_twice_is_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS unknown_kanban_is_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS full_proposes_kanban_quantity FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS full_with_less_quantity FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS full_in_use_is_refused FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_process IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD scan.

    DATA lo_step TYPE REF TO z2ui5_if_mob_step.

    lo_step = io_process.
    result = lo_step->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-unknown
                                                      value = iv_value )
                                is_object  = VALUE #( object     = zcerp_cl_wm_mob_kan=>c_object_kanban
                                                      verify     = abap_true
                                                      changeable = abap_true )
                                is_context = VALUE #( warehouse = `100` ) ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse = `100`
                      t_value   = VALUE #( ( object = zcerp_cl_wm_mob_kan=>c_object_kanban
                                             value  = iv_kanban ) ) ).
    IF iv_quantity IS NOT INITIAL.
      INSERT VALUE #( object = z2ui5_if_mob_types=>c_object-quantity
                      value  = iv_quantity ) INTO TABLE result-t_value.
    ENDIF.

  ENDMETHOD.

  METHOD empty_triggers_replenishment.

    DATA(lo_process) = NEW zcerp_cl_wm_mob_kan( zcerp_cl_wm_mob_kan=>c_id-empty ).

    DATA(ls_step) = scan( io_process = lo_process
                          iv_value   = `0000010002` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_step-status ).
    cl_abap_unit_assert=>assert_equals( exp = `10002`
                                        act = ls_step-value ).

    DATA(ls_post) = CAST z2ui5_if_mob_process( lo_process )->post( context( `10002` ) ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_post-t_display[ label = `Replenishment` ] ) ) ).

    " the container is empty now
    DATA(lo_backend) = NEW zcerp_cl_wm_mob_kan_backend( ).
    CAST zcerp_if_wm_mob_kan_backend( lo_backend )->read_container( EXPORTING iv_kanban    = `10002`
                                                                    IMPORTING es_container = DATA(ls_container) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_wm_mob_kan_backend=>c_status-empty
                                        act = ls_container-status ).

  ENDMETHOD.

  METHOD empty_twice_is_refused.

    DATA(lo_process) = NEW zcerp_cl_wm_mob_kan( zcerp_cl_wm_mob_kan=>c_id-empty ).

    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = scan( io_process = lo_process
                                                    iv_value   = `10003` )-status ).

    " a repeated posting changes nothing
    DATA(ls_post) = CAST z2ui5_if_mob_process( lo_process )->post( context( `10003` ) ).
    cl_abap_unit_assert=>assert_true( ls_post-is_error ).

  ENDMETHOD.

  METHOD unknown_kanban_is_refused.

    DATA(lo_process) = NEW zcerp_cl_wm_mob_kan( zcerp_cl_wm_mob_kan=>c_id-empty ).

    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = scan( io_process = lo_process
                                                    iv_value   = `99999` )-status ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = scan( io_process = lo_process
                                                    iv_value   = `01-01-01` )-status ).

  ENDMETHOD.

  METHOD full_proposes_kanban_quantity.

    DATA(lo_process) = NEW zcerp_cl_wm_mob_kan( zcerp_cl_wm_mob_kan=>c_id-full ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( CAST z2ui5_if_mob_process( lo_process )->get_steps( ) ) ).
    DATA(ls_proposal) = CAST z2ui5_if_mob_proposal( lo_process )->get_proposal(
                            iv_object  = z2ui5_if_mob_types=>c_object-quantity
                            is_context = context( `10011` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `100`
                                        act = ls_proposal-value ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_proposal-unit ).

    DATA(ls_post) = CAST z2ui5_if_mob_process( lo_process )->post( context( iv_kanban   = `10011`
                                                                               iv_quantity = `100` ) ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).

  ENDMETHOD.

  METHOD full_with_less_quantity.

    DATA(lo_process) = NEW zcerp_cl_wm_mob_kan( zcerp_cl_wm_mob_kan=>c_id-full ).

    DATA(ls_post) = CAST z2ui5_if_mob_process( lo_process )->post( context( iv_kanban   = `10003`
                                                                               iv_quantity = `20` ) ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `20`
                                        act = ls_post-t_display[ label = `Quantity` ]-value ).

  ENDMETHOD.

  METHOD full_in_use_is_refused.

    DATA(lo_process) = NEW zcerp_cl_wm_mob_kan( zcerp_cl_wm_mob_kan=>c_id-full ).

    DATA(ls_step) = scan( io_process = lo_process
                          iv_value   = `10002` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_step-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*report it empty first*`
                                         act = ls_step-message ).

  ENDMETHOD.

ENDCLASS.
