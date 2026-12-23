"! Process "Create pick handling unit" (build plan EWM-11): before the
"! picking starts, the worker makes the handling unit the order is picked
"! into. The warehouse order comes from the resource the worker is logged
"! on to - its first order whose product tasks have no pick handling unit
"! yet - or is scanned. Then the packaging material (proposed: the value
"! PACKAGING of the process PICK_HU, z2ui5_if_mob_settings) and the
"! number of the new handling unit: a label scanned, or * for a number EWM
"! assigns. The posting creates the handling unit where the first open
"! task starts and makes it the destination handling unit of the open
"! product tasks of the order.
"!
"! Protection against a repeated posting: when every open product task of
"! the order has a pick handling unit already, nothing is posted. The
"! backend is reached through zcerp_if_ewm_mob_phu_backend only. Nothing of
"! it has run on an ERP system.
CLASS zcerp_cl_ewm_mob_phu DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step_logic.

    CONSTANTS:
      BEGIN OF c_step,
        order     TYPE string VALUE `ORDER`,
        packaging TYPE string VALUE `PACKAGING`,
        new_hu    TYPE string VALUE `NEW_HU`,
      END OF c_step.

    CONSTANTS:
      "! the objects of the process of its own
      BEGIN OF c_object,
        order     TYPE string VALUE `WAREHOUSE_ORDER`,
        packaging TYPE string VALUE `PACKAGING`,
      END OF c_object.

    "! the id of the process
    CONSTANTS c_id TYPE string VALUE `PICK_HU`.
    "! the setting with the packaging material proposed
    CONSTANTS c_parameter_packaging TYPE string VALUE `PACKAGING`.
    "! typed for the number of the handling unit: EWM assigns one
    CONSTANTS c_assign TYPE string VALUE `*`.

    "! @parameter io_backend  | the warehouse - not supplied:
    "!                          zcerp_cl_ewm_mob_phu_backend (business-api)
    "! @parameter io_settings | where the packaging material is set up -
    "!                          not supplied: zcerp_cl_ewm_mob_settings
    METHODS constructor
      IMPORTING
        io_backend  TYPE REF TO zcerp_if_ewm_mob_phu_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_backend  TYPE REF TO zcerp_if_ewm_mob_phu_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.
    " the orders read in this roundtrip
    DATA mt_order    TYPE STANDARD TABLE OF zcerp_if_ewm_mob_phu_backend=>ty_s_order WITH EMPTY KEY.

    " an order, read once per roundtrip
    METHODS order
      IMPORTING
        iv_warehouse  TYPE string
        iv_order      TYPE string
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_phu_backend=>ty_s_order
      RAISING
        z2ui5_cx_mob_error.

    " the order of the work: from the resource, else scanned
    METHODS order_of
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE string.

    " why the order cannot get a pick handling unit - initial: it can
    METHODS refusal
      IMPORTING
        is_order      TYPE zcerp_if_ewm_mob_phu_backend=>ty_s_order
      RETURNING
        VALUE(result) TYPE string.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_phu IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_phu_backend( ).
    ENDIF.
    mo_settings = io_settings.
    IF mo_settings IS NOT BOUND.
      mo_settings = NEW zcerp_cl_ewm_mob_settings( ).
    ENDIF.

    " a number is read as a quantity too, a free label as unknown
    INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-order
                                        iv_object      = c_object-order
                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown )
                                                                  ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                        iv_instruction = `Scan the warehouse order`
                                        io_logic       = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-packaging
                                            iv_object      = c_object-packaging
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                            iv_instruction = `Scan the packaging material &1`
                                            io_proposal    = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-new_hu
                                        iv_object      = z2ui5_if_mob_types=>c_object-dest_hu
                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu )
                                                                  ( z2ui5_if_mob_types=>c_kind-unknown )
                                                                  ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                        iv_instruction = `Scan the label of the new handling unit - * for a new number`
                                        io_logic       = me ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = `Create pick handling unit`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 15
                      s_default_profile = VALUE #(
                          t_object = VALUE #( verify     = abap_true
                                              changeable = abap_true
                                              ( object = c_object-order )
                                              ( object = c_object-packaging )
                                              ( object = z2ui5_if_mob_types=>c_object-dest_hu ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.
    IF cs_context-resource IS INITIAL.
      RETURN.
    ENDIF.
    " the first order of the resource that still needs a pick handling unit
    LOOP AT mo_backend->read_assigned_orders( iv_warehouse = cs_context-warehouse
                                              iv_resource  = cs_context-resource ) INTO DATA(lv_order).
      IF refusal( order( iv_warehouse = cs_context-warehouse
                         iv_order     = lv_order ) ) IS INITIAL.
        cs_context-warehouse_order = lv_order.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    result-object = iv_object.
    IF iv_object = c_object-packaging.
      result-value = to_upper( mo_settings->get_parameter( iv_warehouse = is_context-warehouse
                                                           iv_process   = c_id
                                                           iv_name      = c_parameter_packaging ) ).
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_instruction.

    IF iv_step = c_step-packaging AND is_context-warehouse_order IS NOT INITIAL.
      result = |Order { is_context-warehouse_order }: scan the packaging material|.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_is_needed.

    result = xsdbool( iv_step <> c_step-order OR is_context-warehouse_order IS INITIAL ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_on_token.

    DATA(lv_value) = to_upper( condense( is_token-value ) ).
    result-status = z2ui5_if_mob_types=>c_step_status-error.
    IF lv_value IS INITIAL.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    CASE iv_step.

      WHEN c_step-order.
        TRY.
            DATA(ls_order) = order( iv_warehouse = is_context-warehouse
                                    iv_order     = lv_value ).
          CATCH z2ui5_cx_mob_error INTO DATA(lx_order).
            result-message = lx_order->get_text( ).
            RETURN.
        ENDTRY.
        result-message = refusal( ls_order ).
        IF result-message IS INITIAL.
          result-status = z2ui5_if_mob_types=>c_step_status-done.
          result-value  = ls_order-order.
        ENDIF.

      WHEN c_step-new_hu.
        " a handling unit the lookup knows exists already
        IF is_token-kind = z2ui5_if_mob_types=>c_kind-hu.
          result-message = |Handling unit { lv_value } exists already - scan a new label or * for a new number|.
          RETURN.
        ENDIF.
        IF lv_value <> c_assign AND ( strlen( lv_value ) > 20 OR lv_value CA ` *` ).
          result-message = |{ lv_value } is no handling unit number - scan a new label or * for a new number|.
          RETURN.
        ENDIF.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = lv_value.

      WHEN OTHERS.
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text = |Step { iv_step } is not a step of process { c_id }|.

    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA(lv_order) = order_of( is_context ).
    DATA(lv_packaging) = value_get( is_context = is_context
                                    iv_object  = c_object-packaging ).
    DATA(lv_hu) = value_get( is_context = is_context
                             iv_object  = z2ui5_if_mob_types=>c_object-dest_hu ).
    IF lv_order IS INITIAL OR lv_packaging IS INITIAL OR lv_hu IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Order, packaging material or handling unit missing - nothing posted`.
    ENDIF.

    " read again: a pick handling unit an earlier attempt made is there
    DATA(ls_order) = order( iv_warehouse = is_context-warehouse
                            iv_order     = lv_order
                            iv_fresh     = abap_true ).
    DATA(lv_refusal) = refusal( ls_order ).
    IF lv_refusal IS NOT INITIAL.
      result-is_error = xsdbool( ls_order-t_task IS INITIAL OR ls_order-status = `C` ).
      INSERT |{ lv_refusal } - nothing posted| INTO TABLE result-t_message.
      result-t_display = VALUE #( FOR lv_line IN ls_order-t_hu
                                  ( group = |Order { ls_order-order }|
                                    label = `Handling unit`
                                    value = lv_line ) ).
      RETURN.
    ENDIF.

    DATA(lv_bin) = ls_order-t_task[ 1 ]-source_bin.
    DATA(ls_create) = mo_backend->create_pick_hu( iv_warehouse = is_context-warehouse
                                                  iv_order     = ls_order-order
                                                  iv_packaging = lv_packaging
                                                  iv_hu        = COND #( WHEN lv_hu <> c_assign THEN lv_hu )
                                                  iv_bin       = lv_bin ).
    result-is_error  = ls_create-is_error.
    result-t_message = ls_create-t_message.
    IF ls_create-is_error = abap_true.
      RETURN.
    ENDIF.

    INSERT |Pick handling unit { ls_create-hu } created for warehouse order { ls_order-order } | &&
           |({ lines( ls_order-t_task ) } tasks)| INTO TABLE result-t_message.
    result-t_display = VALUE #( group = |Order { ls_order-order }|
                                ( label = `Pick handling unit` value = ls_create-hu )
                                ( label = `Packaging`          value = lv_packaging )
                                ( label = `Created on`         value = lv_bin )
                                ( label = `Tasks`              value = |{ lines( ls_order-t_task ) }| ) ).

  ENDMETHOD.

  METHOD order.

    DATA(lv_order) = zabaputil_cl_util_util_context=>conv_alpha_out( to_upper( condense( iv_order ) ) ).
    READ TABLE mt_order INTO result WITH KEY order = lv_order.
    IF sy-subrc = 0 AND iv_fresh = abap_false.
      RETURN.
    ENDIF.
    result = mo_backend->read_order( iv_warehouse = iv_warehouse
                                     iv_order     = iv_order ).
    DELETE mt_order WHERE order = lv_order.
    INSERT result INTO TABLE mt_order.

  ENDMETHOD.

  METHOD order_of.

    result = is_context-warehouse_order.
    IF result IS INITIAL.
      result = value_get( is_context = is_context
                          iv_object  = c_object-order ).
    ENDIF.

  ENDMETHOD.

  METHOD refusal.

    IF is_order-status = `C`.
      result = |Warehouse order { is_order-order } is completed|.
    ELSEIF is_order-t_task IS INITIAL.
      result = |Warehouse order { is_order-order } has no open product task|.
    ELSEIF NOT line_exists( is_order-t_task[ dest_hu = `` ] ).
      result = |Every open task of warehouse order { is_order-order } has a pick handling unit already|.
    ENDIF.

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO DATA(ls_value) WITH KEY object = iv_object.
    IF sy-subrc = 0.
      result = to_upper( condense( ls_value-value ) ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
