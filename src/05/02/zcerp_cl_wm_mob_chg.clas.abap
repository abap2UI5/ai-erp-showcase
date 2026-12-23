"! Process "Posting change" (id WM_POSTING_CHANGE, kind POSTING): the worker
"! changes the stock category of a quant on its bin - released from
"! quality inspection, blocked or unblocked.
"! <ul>
"! <li>bin: it has to hold stock</li>
"! <li>material: it has to be on the bin</li>
"! <li>new stock category: F unrestricted, Q quality inspection, S
"! blocked. The quant it comes from follows: unrestricted comes from
"! quality inspection (321) or blocked stock (343), quality inspection
"! (322) and blocked (344) from unrestricted stock. The material has to be
"! on the bin in exactly one such quant - batches and storage units are
"! not told apart here</li>
"! <li>quantity: what is available of the quant is proposed, less is
"! asked for</li>
"! </ul>
"! post( ) reads the quant again and posts only what is still there in the
"! old category: the goods movement in inventory management and the
"! transfer order of the posting change on the same bin. A repeated posting
"! finds the quantity gone and posts nothing. When the transfer order
"! fails after the goods movement, the worker is told - the posting change
"! notice then waits in the warehouse.
"!
"! A change of the material (309) is not offered: business-api has no
"! posting for it yet. The backend is reached through
"! zcerp_if_wm_mob_chg_backend only. Nothing of it has run on an ERP system.
CLASS zcerp_cl_wm_mob_chg DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step_logic.

    "! the id of the process
    CONSTANTS c_id TYPE string VALUE `WM_POSTING_CHANGE`.

    "! the object of the new stock category
    CONSTANTS c_object_category TYPE string VALUE `STOCK_CATEGORY`.

    CONSTANTS:
      BEGIN OF c_step,
        bin      TYPE string VALUE `BIN`,
        material TYPE string VALUE `MATERIAL`,
        category TYPE string VALUE `CATEGORY`,
        quantity TYPE string VALUE `QUANTITY`,
      END OF c_step.

    CONSTANTS:
      "! the stock categories as the worker enters them
      BEGIN OF c_category,
        unrestricted TYPE string VALUE `F`,
        quality      TYPE string VALUE `Q`,
        blocked      TYPE string VALUE `S`,
      END OF c_category.

    "! @parameter io_backend | the warehouse - not supplied: LE-WM through
    "!                         business-api (zcerp_cl_wm_mob_chg_backend)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_wm_mob_chg_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_buffer,
        warehouse TYPE string,
        bin       TYPE string,
        t_quant   TYPE zcerp_if_wm_mob_chg_backend=>ty_t_quant,
      END OF ty_s_buffer.
    TYPES ty_t_buffer TYPE STANDARD TABLE OF ty_s_buffer WITH EMPTY KEY.

    DATA mo_backend TYPE REF TO zcerp_if_wm_mob_chg_backend.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA mt_buffer  TYPE ty_t_buffer.

    " the quants of a bin; raises when they cannot be read
    METHODS quants_get
      IMPORTING
        iv_warehouse  TYPE string
        iv_bin        TYPE string
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_wm_mob_chg_backend=>ty_t_quant
      RAISING
        z2ui5_cx_mob_error.

    " the one quant the change comes from, with its movement type
    METHODS source
      IMPORTING
        it_quant         TYPE zcerp_if_wm_mob_chg_backend=>ty_t_quant
        iv_material      TYPE string
        iv_category      TYPE string
      EXPORTING
        es_quant         TYPE zcerp_if_wm_mob_chg_backend=>ty_s_quant
        ev_movement_type TYPE string
        ev_refusal       TYPE string.

    " F, Q or S of what the worker entered - initial: not a category
    METHODS category_of
      IMPORTING
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS category_text
      IMPORTING
        iv_category   TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    METHODS quantity_text
      IMPORTING
        iv_quantity   TYPE zcerp_if_wm_mob_chg_backend=>ty_quantity
        iv_decimal    TYPE c DEFAULT ','
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_wm_mob_chg IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_wm_mob_chg_backend( ).
    ENDIF.

    mt_step = VALUE #(
        ( NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-bin
                                       iv_object      = z2ui5_if_mob_types=>c_object-source_bin
                                       it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                       iv_instruction = `Scan bin`
                                       io_logic       = me ) )
        ( NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-material
                                       iv_object      = z2ui5_if_mob_types=>c_object-product
                                       it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                       iv_instruction = `Scan material`
                                       iv_label       = `Material`
                                       io_logic       = me ) )
        ( NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-category
                                       iv_object      = c_object_category
                                       it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) )
                                       iv_instruction = `Enter the new stock category: F unrestricted, Q quality inspection, S blocked`
                                       iv_label       = `New stock category`
                                       io_logic       = me ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                           iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                           it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                           iv_instruction = `Enter quantity (&1 to transfer)`
                                           io_proposal    = me ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-wm
                      title             = `Transfer posting`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 50
                      s_default_profile = VALUE #( t_object = VALUE #(
                          ( object = z2ui5_if_mob_types=>c_object-source_bin verify = abap_true changeable = abap_true )
                          ( object = z2ui5_if_mob_types=>c_object-product    verify = abap_true changeable = abap_true )
                          ( object = c_object_category                          verify = abap_true changeable = abap_true )
                          ( object = z2ui5_if_mob_types=>c_object-quantity   verify = abap_true changeable = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " ad-hoc work: the worker brings it
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    result-object = iv_object.
    IF iv_object <> z2ui5_if_mob_types=>c_object-quantity.
      RETURN.
    ENDIF.

    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    DATA(lv_category) = value_get( is_context = is_context
                                   iv_object  = c_object_category )-value.
    IF lv_bin IS INITIAL OR lv_category IS INITIAL.
      RETURN.
    ENDIF.
    source( EXPORTING it_quant    = quants_get( iv_warehouse = is_context-warehouse
                                                iv_bin       = lv_bin )
                      iv_material = value_get( is_context = is_context
                                               iv_object  = z2ui5_if_mob_types=>c_object-product )-value
                      iv_category = lv_category
            IMPORTING es_quant    = DATA(ls_quant)
                      ev_refusal  = DATA(lv_refusal) ).
    IF lv_refusal IS NOT INITIAL.
      RETURN.
    ENDIF.
    result-value = quantity_text( iv_quantity = ls_quant-available
                                  iv_decimal  = '.' ).
    result-unit  = ls_quant-unit.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_instruction.

    " every step asks what it was created with
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_on_token.

    DATA(lv_value) = to_upper( condense( is_token-value ) ).
    IF lv_value IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `Nothing was scanned` ).
      RETURN.
    ENDIF.

    DATA(lv_bin) = COND string( WHEN iv_step = c_step-bin
                                THEN lv_value
                                ELSE value_get( is_context = is_context
                                                iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value ).
    IF lv_bin IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `Scan the bin first` ).
      RETURN.
    ENDIF.
    DATA(lt_quant) = quants_get( iv_warehouse = is_context-warehouse
                                 iv_bin       = lv_bin ).

    CASE iv_step.
      WHEN c_step-bin.
        IF lt_quant IS INITIAL.
          result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                            message = |There is no stock on bin { lv_bin }| ).
          RETURN.
        ENDIF.

      WHEN c_step-material.
        IF NOT line_exists( lt_quant[ material = lv_value ] ).
          result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                            message = |Material { lv_value } is not on bin { lv_bin }| ).
          RETURN.
        ENDIF.

      WHEN c_step-category.
        lv_value = category_of( lv_value ).
        IF lv_value IS INITIAL.
          result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                            message = |{ is_token-value } is not a stock category - enter F, Q or S| ).
          RETURN.
        ENDIF.
        source( EXPORTING it_quant    = lt_quant
                          iv_material = value_get( is_context = is_context
                                                   iv_object  = z2ui5_if_mob_types=>c_object-product )-value
                          iv_category = lv_value
                IMPORTING ev_refusal  = DATA(lv_refusal) ).
        IF lv_refusal IS NOT INITIAL.
          result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                            message = lv_refusal ).
          RETURN.
        ENDIF.
    ENDCASE.

    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = lv_value ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lv_quantity TYPE zcerp_if_wm_mob_chg_backend=>ty_quantity.
    DATA lv_document TYPE string.
    DATA lv_to       TYPE string.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_bin) = to_upper( condense( value_get( is_context = is_context
                                                  iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value ) ).
    DATA(lv_material) = to_upper( condense( value_get( is_context = is_context
                                                       iv_object  = z2ui5_if_mob_types=>c_object-product )-value ) ).
    DATA(lv_category) = value_get( is_context = is_context
                                   iv_object  = c_object_category )-value.
    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    IF lv_bin IS INITIAL OR lv_material IS INITIAL OR lv_category IS INITIAL OR ls_quantity-value IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Not everything is scanned - nothing posted`.
    ENDIF.
    TRY.
        lv_quantity = condense( ls_quantity-value ).
      CATCH cx_sy_conversion_error INTO DATA(lx_conversion).
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text     = |{ ls_quantity-value } is not a quantity - nothing posted|
            previous = lx_conversion.
    ENDTRY.
    IF lv_quantity <= 0.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `The quantity must be greater than zero - nothing posted`.
    ENDIF.

    " read again: what an earlier attempt changed is gone from the old category
    source( EXPORTING it_quant         = quants_get( iv_warehouse = is_context-warehouse
                                                     iv_bin       = lv_bin
                                                     iv_fresh     = abap_true )
                      iv_material      = lv_material
                      iv_category      = lv_category
            IMPORTING es_quant         = DATA(ls_quant)
                      ev_movement_type = DATA(lv_movement_type)
                      ev_refusal       = DATA(lv_refusal) ).
    IF lv_refusal IS NOT INITIAL.
      result-is_error = abap_true.
      INSERT |{ lv_refusal } - the transfer posting may already be posted. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF ls_quantity-unit IS NOT INITIAL AND to_upper( ls_quantity-unit ) <> to_upper( ls_quant-unit ).
      result-is_error = abap_true.
      INSERT |Unit { ls_quantity-unit } is not the unit { ls_quant-unit } of the stock. Nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF ls_quant-available < lv_quantity.
      result-is_error = abap_true.
      INSERT |Only { quantity_text( ls_quant-available ) } { ls_quant-unit } { category_text( ls_quant-category ) } | &&
             |left on bin { lv_bin } - the transfer posting may already be posted. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    mo_backend->transfer( EXPORTING iv_warehouse      = is_context-warehouse
                                    is_transfer       = VALUE #( s_quant       = ls_quant
                                                                 movement_type = lv_movement_type
                                                                 quantity      = lv_quantity )
                          IMPORTING ev_document       = lv_document
                                    ev_transfer_order = lv_to
                                    ev_is_error       = lv_is_error
                                    et_message        = lt_message ).
    result-is_error = lv_is_error.
    IF lv_is_error = abap_true.
      result-t_message = lt_message.
      RETURN.
    ENDIF.

    INSERT |{ quantity_text( lv_quantity ) } { ls_quant-unit } { lv_material } on bin { lv_bin } transferred: | &&
           |{ category_text( ls_quant-category ) } to { category_text( lv_category ) } (material document { lv_document })|
           INTO TABLE result-t_message.
    IF lv_to IS INITIAL.
      INSERT |No transfer order created - process the posting change notice in the warehouse| INTO TABLE result-t_message.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
    ENDIF.

    DATA(lv_group) = |Material { lv_material } on bin { lv_bin }|.
    result-t_display = VALUE #( ( group = lv_group
                                  label = `Transferred`
                                  value = quantity_text( lv_quantity )
                                  unit  = ls_quant-unit )
                                ( group = lv_group
                                  label = `Stock category`
                                  value = |{ category_text( ls_quant-category ) } to { category_text( lv_category ) }| )
                                ( group = lv_group
                                  label = `Movement type`
                                  value = lv_movement_type )
                                ( group = lv_group
                                  label = `Material document`
                                  value = lv_document )
                                ( group = lv_group
                                  label = `Transfer order`
                                  value = COND #( WHEN lv_to IS INITIAL THEN `not created` ELSE lv_to ) ) ).
    IF ls_quant-batch IS NOT INITIAL.
      INSERT VALUE #( group = lv_group
                      label = `Batch`
                      value = ls_quant-batch ) INTO TABLE result-t_display.
    ENDIF.

  ENDMETHOD.

  METHOD quants_get.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_bin) = to_upper( condense( iv_bin ) ).
    IF iv_fresh = abap_false.
      READ TABLE mt_buffer INTO DATA(ls_buffer) WITH KEY warehouse = iv_warehouse
                                                         bin       = lv_bin.
      IF sy-subrc = 0.
        result = ls_buffer-t_quant.
        RETURN.
      ENDIF.
    ENDIF.

    mo_backend->read_quants( EXPORTING iv_warehouse = iv_warehouse
                                       iv_bin       = lv_bin
                             IMPORTING et_quant     = result
                                       ev_is_error  = lv_is_error
                                       et_message   = lt_message ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = COND #( WHEN lt_message IS NOT INITIAL
                         THEN lt_message[ 1 ]
                         ELSE |The stock on bin { lv_bin } could not be read| ).
    ENDIF.
    LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_quant>).
      <ls_quant>-material = to_upper( <ls_quant>-material ).
    ENDLOOP.

    DELETE mt_buffer WHERE warehouse = iv_warehouse AND bin = lv_bin.
    INSERT VALUE #( warehouse = iv_warehouse
                    bin       = lv_bin
                    t_quant   = result ) INTO TABLE mt_buffer.

  ENDMETHOD.

  METHOD source.

    DATA lt_source TYPE zcerp_if_wm_mob_chg_backend=>ty_t_quant.

    CLEAR: es_quant, ev_movement_type, ev_refusal.
    DATA(lv_material) = to_upper( condense( iv_material ) ).

    LOOP AT it_quant INTO DATA(ls_quant) WHERE material = lv_material AND available > 0.
      " the stock category of the quant as the worker enters it
      DATA(lv_from) = COND string( WHEN ls_quant-category IS INITIAL THEN c_category-unrestricted ELSE ls_quant-category ).
      IF ( iv_category = c_category-unrestricted AND ( lv_from = c_category-quality OR lv_from = c_category-blocked ) )
          OR ( iv_category <> c_category-unrestricted AND lv_from = c_category-unrestricted ).
        INSERT ls_quant INTO TABLE lt_source.
      ENDIF.
    ENDLOOP.

    CASE lines( lt_source ).
      WHEN 0.
        ev_refusal = COND #( WHEN iv_category = c_category-unrestricted
                             THEN |Material { lv_material } is not here in quality inspection or blocked|
                             ELSE |Material { lv_material } is not here unrestricted| ).
        RETURN.
      WHEN 1.
        es_quant = lt_source[ 1 ].
      WHEN OTHERS.
        ev_refusal = |Material { lv_material } is here in { lines( lt_source ) } quants (batches, storage units | &&
                     |or stock categories) - this process does not tell them apart|.
        RETURN.
    ENDCASE.

    ev_movement_type = SWITCH #( iv_category
                                 WHEN c_category-quality THEN `322`
                                 WHEN c_category-blocked THEN `344`
                                 ELSE COND #( WHEN es_quant-category = c_category-quality THEN `321` ELSE `343` ) ).

  ENDMETHOD.

  METHOD category_of.

    result = SWITCH #( iv_value
                       WHEN `F` OR `FREE` OR `U` THEN c_category-unrestricted
                       WHEN `Q` OR `QM`          THEN c_category-quality
                       WHEN `S` OR `BLOCKED`     THEN c_category-blocked ).

  ENDMETHOD.

  METHOD category_text.

    result = SWITCH #( iv_category
                       WHEN `` OR c_category-unrestricted THEN `unrestricted`
                       WHEN c_category-quality            THEN `quality inspection`
                       WHEN c_category-blocked            THEN `blocked`
                       ELSE iv_category ).

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO result WITH KEY object = iv_object.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD quantity_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = iv_quantity
                                                                          sep_decimal = iv_decimal ).

  ENDMETHOD.

ENDCLASS.
