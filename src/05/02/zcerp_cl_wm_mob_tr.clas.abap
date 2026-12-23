"! Process "Create transfer requirement" (WM-02): the worker reports what is
"! needed where - material, quantity and the destination bin - and post( )
"! creates a transfer requirement of the movement type c_movement_type
"! (set up per warehouse: MOVEMENT_TYPE of zcerp_cl_wm_mob_settings). The
"! second variant of the process (c_id-with_order) creates its transfer
"! order at once; LE-WM then searches the stock for it.
"!
"! The plant and storage location of the warehouse are values of the setup
"! (PLANT, STORAGE_LOCATION); without them nothing is posted. Nothing is
"! proposed: the steps capture what is scanned. A requirement has no key
"! the worker brings along, so a repeated posting creates a second one -
"! the app posts once per attempt. Nothing of it has run on an ERP system.
CLASS zcerp_cl_wm_mob_tr DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step_hint.

    CONSTANTS:
      "! the ids of the two variants
      BEGIN OF c_id,
        "! the requirement only
        requirement TYPE string VALUE `WM_TR_CREATE`,
        "! the requirement and its transfer order
        with_order  TYPE string VALUE `WM_TR_CREATE_TO`,
      END OF c_id.

    "! the WM movement type when none is set up: 319, replenishment
    CONSTANTS c_movement_type TYPE string VALUE `319`.

    CONSTANTS:
      BEGIN OF c_step,
        product  TYPE string VALUE `PRODUCT`,
        quantity TYPE string VALUE `QUANTITY`,
        dest_bin TYPE string VALUE `DEST_BIN`,
      END OF c_step.

    "! @parameter iv_id       | a value of c_id - initial: c_id-requirement
    "! @parameter io_backend  | LE-WM - not supplied: zcerp_cl_wm_mob_tr_backend
    "! @parameter io_settings | not supplied: zcerp_cl_wm_mob_settings
    METHODS constructor
      IMPORTING
        iv_id       TYPE string OPTIONAL
        io_backend  TYPE REF TO zcerp_if_wm_mob_tr_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mv_id       TYPE string.
    DATA mo_backend  TYPE REF TO zcerp_if_wm_mob_tr_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.
    " the cache of one roundtrip: the base unit of the material mv_material
    DATA mv_material TYPE string.
    DATA mv_unit     TYPE string.

    " the base unit of the collected material - initial: none collected
    METHODS unit_of
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE string.

    " the collected value of an object; raises when it is missing
    CLASS-METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value
      RAISING
        z2ui5_cx_mob_error.

    " a value of the setup; raises when it is not set up
    METHODS parameter
      IMPORTING
        iv_warehouse  TYPE string
        iv_name       TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_wm_mob_tr IMPLEMENTATION.

  METHOD constructor.

    mv_id = COND #( WHEN iv_id = c_id-with_order THEN c_id-with_order ELSE c_id-requirement ).
    mo_backend = COND #( WHEN io_backend IS BOUND THEN io_backend ELSE NEW zcerp_cl_wm_mob_tr_backend( ) ).
    mo_settings = COND #( WHEN io_settings IS BOUND THEN io_settings ELSE NEW zcerp_cl_wm_mob_settings( ) ).

    " capture mode: nothing is proposed but the unit of the quantity
    mt_step = VALUE #(
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-product
                                           iv_object      = z2ui5_if_mob_types=>c_object-product
                                           it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                           iv_instruction = `Scan material`
                                           iv_label       = `Material`
                                           io_proposal    = me ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                        iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                        iv_instruction = `Enter quantity`
                                        io_proposal    = me
                                        io_hint        = me ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-dest_bin
                                           iv_object      = z2ui5_if_mob_types=>c_object-dest_bin
                                           it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                           iv_instruction = `Scan the destination bin the requirement is for`
                                           io_proposal    = me ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #(
        id                = mv_id
        area              = zcerp_cl_99_mob_hosts=>cs_module-wm
        title             = COND #( WHEN mv_id = c_id-with_order
                                    THEN `Transfer requirement with transfer order`
                                    ELSE `Create transfer requirement` )
        kind              = z2ui5_if_mob_types=>c_process_kind-posting
        needs_resource    = abap_false
        sort              = COND #( WHEN mv_id = c_id-with_order THEN 21 ELSE 20 )
        s_default_profile = VALUE #(
            t_object = VALUE #(
                ( object = z2ui5_if_mob_types=>c_object-product  verify = abap_true changeable = abap_true )
                ( object = z2ui5_if_mob_types=>c_object-quantity verify = abap_true changeable = abap_true )
                ( object = z2ui5_if_mob_types=>c_object-dest_bin verify = abap_true changeable = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " ad-hoc work: there is nothing to fetch, the worker brings it
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    " only the unit: a quantity without one is taken in the base unit
    result-object = iv_object.
    IF iv_object = z2ui5_if_mob_types=>c_object-quantity.
      result-unit = unit_of( is_context ).
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_hint~get_hint.

    IF iv_step = c_step-quantity.
      DATA(lv_unit) = unit_of( is_context ).
      IF lv_unit IS NOT INITIAL.
        result = |in { lv_unit }|.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lv_requirement TYPE string.
    DATA lv_order       TYPE string.
    DATA lv_is_error    TYPE abap_bool.
    DATA lt_message     TYPE string_table.

    DATA(lv_material) = to_upper( value_get( is_context = is_context
                                             iv_object  = z2ui5_if_mob_types=>c_object-product )-value ).
    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    DATA(ls_dest) = zcerp_cl_wm_mob_util=>bin_find( iv_warehouse = is_context-warehouse
                                                    iv_bin       = value_get( is_context = is_context
                                                                              iv_object  = z2ui5_if_mob_types=>c_object-dest_bin )-value ).
    DATA(lv_quantity) = zcerp_cl_wm_mob_util=>quantity( ls_quantity-value ).
    DATA(lv_unit) = unit_of( is_context ).
    IF ls_quantity-unit IS NOT INITIAL AND to_upper( ls_quantity-unit ) <> lv_unit.
      result-is_error = abap_true.
      INSERT |Unit { ls_quantity-unit } is not the base unit { lv_unit } of { lv_material } - nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(lv_plant) = parameter( iv_warehouse = is_context-warehouse
                                iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-plant ).
    DATA(lv_storage_location) = parameter( iv_warehouse = is_context-warehouse
                                           iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-storage_location ).
    DATA(lv_movement_type) = mo_settings->get_parameter( iv_warehouse = is_context-warehouse
                                                         iv_process   = mv_id
                                                         iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-movement_type ).
    IF lv_movement_type IS INITIAL.
      lv_movement_type = c_movement_type.
    ENDIF.

    mo_backend->create( EXPORTING iv_warehouse        = is_context-warehouse
                                  iv_movement_type    = lv_movement_type
                                  iv_plant            = lv_plant
                                  iv_storage_location = lv_storage_location
                                  iv_material         = lv_material
                                  iv_quantity         = lv_quantity
                                  iv_unit             = lv_unit
                                  iv_dest_type        = ls_dest-type
                                  iv_dest_bin         = ls_dest-bin
                        IMPORTING ev_requirement      = lv_requirement
                                  ev_is_error         = lv_is_error
                                  et_message          = lt_message ).
    IF lv_is_error = abap_true.
      result-is_error = abap_true.
      INSERT |Transfer requirement not created - nothing posted| INTO TABLE result-t_message.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(lv_text) = zcerp_cl_wm_mob_util=>quantity_text( lv_quantity ).
    INSERT |Transfer requirement { lv_requirement } created: { lv_text } { lv_unit } { lv_material } to { ls_dest-type }/{ ls_dest-bin }|
           INTO TABLE result-t_message.
    result-t_display = VALUE #( ( group = `Created` label = `Transfer requirement` value = lv_requirement )
                                ( group = `Created` label = `Material`        value = lv_material )
                                ( group = `Created` label = `Quantity`           value = lv_text unit = lv_unit )
                                ( group = `Created` label = `Dest. bin`      value = |{ ls_dest-type }/{ ls_dest-bin }| ) ).
    IF mv_id <> c_id-with_order.
      RETURN.
    ENDIF.

    " the requirement is posted: a failing order is reported, not an error -
    " posting again would create a second requirement
    mo_backend->create_order( EXPORTING iv_warehouse   = is_context-warehouse
                                        iv_requirement = lv_requirement
                              IMPORTING ev_order       = lv_order
                                        ev_is_error    = lv_is_error
                                        et_message     = lt_message ).
    IF lv_is_error = abap_true.
      INSERT |Transfer order for requirement { lv_requirement } not created - the requirement stays open| INTO TABLE result-t_message.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    INSERT |Transfer order { lv_order } created| INTO TABLE result-t_message.
    INSERT VALUE #( group = `Created` label = `Transfer order` value = lv_order ) INTO TABLE result-t_display.

  ENDMETHOD.

  METHOD unit_of.

    DATA(lv_material) = to_upper( condense( VALUE #( is_context-t_value[ object = z2ui5_if_mob_types=>c_object-product ]-value OPTIONAL ) ) ).
    IF lv_material IS INITIAL.
      RETURN.
    ENDIF.
    IF lv_material <> mv_material.
      mv_unit     = to_upper( mo_backend->read_unit( lv_material ) ).
      mv_material = lv_material.
    ENDIF.
    result = mv_unit.

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO result WITH KEY object = iv_object.
    IF sy-subrc <> 0 OR result-value IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |{ iv_object } is not scanned - nothing posted|.
    ENDIF.
    result-value = condense( result-value ).

  ENDMETHOD.

  METHOD parameter.

    result = mo_settings->get_parameter( iv_warehouse = iv_warehouse
                                         iv_process   = mv_id
                                         iv_name      = iv_name ).
    IF result IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |{ iv_name } is not set up for warehouse number { iv_warehouse } - nothing posted|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
