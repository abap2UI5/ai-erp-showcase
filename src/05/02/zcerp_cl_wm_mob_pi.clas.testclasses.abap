" The process "Physical inventory count" under ABAP Unit: the warehouse is
" a test double of zcerp_if_wm_mob_pi_backend, business-api is never called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_wm_mob_pi_backend.

    DATA t_item      TYPE zcerp_if_wm_mob_pi_backend=>ty_t_item.
    DATA count_error TYPE abap_bool.
    DATA counts      TYPE i.
    DATA s_count     TYPE zcerp_if_wm_mob_pi_backend=>ty_s_count.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_pi_backend~read_items.

    CLEAR: et_item, ev_is_error, et_message.
    LOOP AT t_item INTO DATA(ls_item) WHERE bin = iv_bin.
      INSERT ls_item INTO TABLE et_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_pi_backend~count.

    CLEAR: ev_is_error, et_message.
    IF count_error = abap_true.
      ev_is_error = abap_true.
      INSERT `Inventory document blocked` INTO TABLE et_message.
      RETURN.
    ENDIF.
    counts  = counts + 1.
    s_count = is_count.
    LOOP AT t_item ASSIGNING FIELD-SYMBOL(<ls_item>) WHERE document = is_count-document AND item = is_count-item.
      <ls_item>-counted = abap_true.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_process DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO ltd_backend.
    DATA mo_process TYPE REF TO zcerp_cl_wm_mob_pi.

    METHODS setup.

    METHODS token
      IMPORTING
        iv_step       TYPE string
        iv_value      TYPE string
        iv_answer     TYPE string OPTIONAL
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS context
      IMPORTING
        iv_bin        TYPE string
        iv_material   TYPE string OPTIONAL
        iv_quantity   TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS bin_without_inventory FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS material_not_on_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS difference_asks_recount FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS empty_bin_skips_material FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS count_posts_once FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS zero_count_and_open_items FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS material_step_counts FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS counted_labels_are_the_count FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_process IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_item = VALUE #(
        ( document = `7` item = `1` storage_type = `002` bin = `02-01-02` material = `P-100` plant = `1000`
          category = `Q` book = 10 unit = `PC` )
        ( document = `7` item = `2` storage_type = `002` bin = `02-01-03` material = `V-500` plant = `1000`
          book = 10 unit = `PC` )
        ( document = `7` item = `3` storage_type = `002` bin = `02-01-03` material = `V-500` plant = `1000`
          category = `S` book = 12 unit = `PC` )
        ( document = `7` item = `4` storage_type = `002` bin = `02-01-04` unit = `` )
        ( document = `6` item = `1` storage_type = `002` bin = `02-02-03` material = `M-700` book = 3 unit = `PC`
          counted = abap_true ) ).
    mo_process = NEW #( mo_backend ).

  ENDMETHOD.

  METHOD token.

    DATA lv_kind TYPE string.

    lv_kind = SWITCH #( iv_step
                        WHEN zcerp_cl_wm_mob_pi=>c_step-bin      THEN z2ui5_if_mob_types=>c_kind-bin
                        WHEN zcerp_cl_wm_mob_pi=>c_step-material THEN z2ui5_if_mob_types=>c_kind-product
                        ELSE                                          z2ui5_if_mob_types=>c_kind-quantity ).
    result = CAST z2ui5_if_mob_step_logic( mo_process )->step_on_token( iv_step    = iv_step
                                                                           is_token   = VALUE #( kind  = lv_kind
                                                                                                 value = iv_value )
                                                                           is_object  = VALUE #( )
                                                                           iv_answer  = iv_answer
                                                                           is_context = is_context ).

  ENDMETHOD.

  METHOD context.

    result-warehouse = `100`.
    INSERT VALUE #( object = z2ui5_if_mob_types=>c_object-source_bin value = iv_bin ) INTO TABLE result-t_value.
    IF iv_material IS NOT INITIAL.
      INSERT VALUE #( object = z2ui5_if_mob_types=>c_object-product value = iv_material ) INTO TABLE result-t_value.
    ENDIF.
    IF iv_quantity IS NOT INITIAL.
      INSERT VALUE #( object = z2ui5_if_mob_types=>c_object-quantity value = iv_quantity unit = `PC` ) INTO TABLE result-t_value.
    ENDIF.

  ENDMETHOD.

  METHOD bin_without_inventory.

    DATA(ls_result) = token( iv_step    = zcerp_cl_wm_mob_pi=>c_step-bin
                             iv_value   = `01-01-01`
                             is_context = VALUE #( warehouse = `100` ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).

    ls_result = token( iv_step    = zcerp_cl_wm_mob_pi=>c_step-bin
                       iv_value   = `02-02-03`
                       is_context = VALUE #( warehouse = `100` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Bin 02-02-03 is already counted`
                                        act = ls_result-message ).

    ls_result = token( iv_step    = zcerp_cl_wm_mob_pi=>c_step-bin
                       iv_value   = `02-01-02`
                       is_context = VALUE #( warehouse = `100` ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).

  ENDMETHOD.

  METHOD material_not_on_bin.

    DATA(ls_result) = token( iv_step    = zcerp_cl_wm_mob_pi=>c_step-material
                             iv_value   = `V-500`
                             is_context = context( `02-01-02` ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).

  ENDMETHOD.

  METHOD difference_asks_recount.

    DATA(ls_context) = context( iv_bin      = `02-01-02`
                                iv_material = `P-100` ).

    " the book quantity: taken without a question
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = token( iv_step    = zcerp_cl_wm_mob_pi=>c_step-quantity
                                                     iv_value   = `10`
                                                     is_context = ls_context )-status ).
    " another quantity: count again
    DATA(ls_result) = token( iv_step    = zcerp_cl_wm_mob_pi=>c_step-quantity
                             iv_value   = `9`
                             is_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-question
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_wm_mob_pi=>c_question_recount
                                        act = ls_result-s_question-id ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = token( iv_step    = zcerp_cl_wm_mob_pi=>c_step-quantity
                                                     iv_value   = `9`
                                                     iv_answer  = z2ui5_if_mob_types=>c_answer-no
                                                     is_context = ls_context )-status ).
    ls_result = token( iv_step    = zcerp_cl_wm_mob_pi=>c_step-quantity
                       iv_value   = `9`
                       iv_answer  = z2ui5_if_mob_types=>c_answer-yes
                       is_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_result-unit ).

  ENDMETHOD.

  METHOD empty_bin_skips_material.

    DATA(lo_logic) = CAST z2ui5_if_mob_step_logic( mo_process ).
    cl_abap_unit_assert=>assert_false( lo_logic->step_is_needed( iv_step    = zcerp_cl_wm_mob_pi=>c_step-material
                                                                 is_context = context( `02-01-04` ) ) ).
    cl_abap_unit_assert=>assert_true( lo_logic->step_is_needed( iv_step    = zcerp_cl_wm_mob_pi=>c_step-material
                                                                is_context = context( `02-01-02` ) ) ).

    DATA(ls_post) = CAST z2ui5_if_mob_process( mo_process )->post( context( iv_bin      = `02-01-04`
                                                                               iv_quantity = `0` ) ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_true( mo_backend->s_count-zero ).
    cl_abap_unit_assert=>assert_equals( exp = `4`
                                        act = mo_backend->s_count-item ).

  ENDMETHOD.

  METHOD count_posts_once.

    DATA(ls_context) = context( iv_bin      = `02-01-02`
                                iv_material = `P-100`
                                iv_quantity = `9` ).

    DATA(ls_post) = CAST z2ui5_if_mob_process( mo_process )->post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `Q`
                                        act = mo_backend->s_count-category ).

    ls_post = CAST z2ui5_if_mob_process( mo_process )->post( ls_context ).
    cl_abap_unit_assert=>assert_true( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->counts ).

  ENDMETHOD.

  METHOD zero_count_and_open_items.

    DATA(ls_post) = CAST z2ui5_if_mob_process( mo_process )->post( context( iv_bin      = `02-01-03`
                                                                               iv_material = `V-500`
                                                                               iv_quantity = `0` ) ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = mo_backend->s_count-item ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_post-t_message ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = ls_post-t_display[ label = `Still open` ]-value ).

    " the second item of the same material on the bin is next
    ls_post = CAST z2ui5_if_mob_process( mo_process )->post( context( iv_bin      = `02-01-03`
                                                                         iv_material = `V-500`
                                                                         iv_quantity = `12` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `3`
                                        act = mo_backend->s_count-item ).

  ENDMETHOD.

  METHOD material_step_counts.

    " the camera counts labels at the material step only
    LOOP AT mo_process->z2ui5_if_mob_process~get_steps( ) INTO DATA(lo_step).
      DATA(ls_info) = lo_step->describe( VALUE #( ) ).
      cl_abap_unit_assert=>assert_equals( act = ls_info-count
                                          exp = xsdbool( ls_info-id = zcerp_cl_wm_mob_pi=>c_step-material )
                                          msg = ls_info-id ).
    ENDLOOP.

  ENDMETHOD.

  METHOD counted_labels_are_the_count.

    " ten cartons of V-500 in one picture: the material, then 10
    DATA(lo_flow) = NEW z2ui5_cl_mob_flow( io_process = mo_process
                                          is_profile = mo_process->z2ui5_if_mob_process~describe( )-s_default_profile
                                          io_exit    = z2ui5_cl_mob_exit=>set_instance( ) ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context( warehouse = `100`
                                                               process   = zcerp_cl_wm_mob_pi=>c_id ).
    lo_flow->start( CHANGING cs_context = ls_context ).
    DATA(ls_result) = lo_flow->scan( EXPORTING it_token   = VALUE #( ( element = 1
                                                                       kind    = z2ui5_if_mob_types=>c_kind-bin
                                                                       value   = `02-01-03`
                                                                       raw     = `02-01-03` ) )
                                     CHANGING  cs_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( act = ls_result-status
                                        exp = z2ui5_if_mob_types=>c_flow_status-accepted ).
    cl_abap_unit_assert=>assert_true( z2ui5_cl_mob_feed=>counts( lo_flow->current_step( ls_context ) ) ).

    DATA(lt_entry) = z2ui5_cl_mob_feed=>of_camera( it_code  = VALUE #( ( text = `V-500` format = `Code128` count = 10 ) )
                                                   iv_count = abap_true ).
    LOOP AT lt_entry INTO DATA(ls_entry).
      " the code is read as the material, as the scan engine would read it
      ls_result = lo_flow->scan( EXPORTING it_token   = VALUE #( ( element = 1
                                                                   kind    = COND #( WHEN ls_entry-kind IS INITIAL
                                                                                     THEN z2ui5_if_mob_types=>c_kind-product
                                                                                     ELSE ls_entry-kind )
                                                                   value   = ls_entry-value
                                                                   raw     = ls_entry-value ) )
                                 CHANGING  cs_context = ls_context ).
      cl_abap_unit_assert=>assert_equals( act = ls_result-status
                                          exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                          msg = ls_entry-value ).
    ENDLOOP.

    cl_abap_unit_assert=>assert_equals( act = ls_context-t_value[ object = z2ui5_if_mob_types=>c_object-product ]-value
                                        exp = `V-500` ).
    cl_abap_unit_assert=>assert_equals( act = ls_context-t_value[ object = z2ui5_if_mob_types=>c_object-quantity ]-value
                                        exp = `10` ).
    cl_abap_unit_assert=>assert_true( lo_flow->is_complete( ls_context ) ).
    z2ui5_cl_mob_exit=>reset( ).

  ENDMETHOD.

ENDCLASS.
