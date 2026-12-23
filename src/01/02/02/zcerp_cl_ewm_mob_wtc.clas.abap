"! Process "Create warehouse task" - the ad-hoc move from bin to bin, as
"! every RF menu has it (build plan EWM-10). The worker scans the source
"! bin, then either a handling unit on it or a product that lies loose on
"! it, for a product the quantity, and the destination bin. The posting
"! creates the warehouse task and confirms it at once.
"!
"! A handling unit moves as a whole; a product only when it lies loose on
"! the bin in exactly one stock item (one batch, one stock type) - the
"! quantity proposed is that of the stock item, less is asked for, more is
"! refused. Stock in a handling unit is moved with its handling unit, or
"! repacked first (process REPACK). A handling unit with an open task is
"! not moved.
"!
"! The warehouse process type of the task is set up per warehouse: the
"! value PROCESS_TYPE of the process WT_CREATE (z2ui5_if_mob_settings,
"! on a system the table zcerp_ewm_mob_par). Without it nothing is posted.
"!
"! Protection against a repeated posting: the posting reads the source
"! again - a handling unit that is on the destination bin already, or a
"! quantity that is no longer on the source bin, is not moved a second
"! time. Not covered: a repeated partial quantity while the source still
"! holds enough (as in "Goods issue"). The backend is reached through
"! zcerp_if_ewm_mob_wtc_backend only. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_ewm_mob_wtc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step_logic.

    CONSTANTS:
      BEGIN OF c_step,
        source_bin TYPE string VALUE `SOURCE_BIN`,
        source_hu  TYPE string VALUE `SOURCE_HU`,
        product    TYPE string VALUE `PRODUCT`,
        quantity   TYPE string VALUE `QUANTITY`,
        dest_bin   TYPE string VALUE `DEST_BIN`,
      END OF c_step.

    "! the id of the process
    CONSTANTS c_id TYPE string VALUE `WT_CREATE`.

    "! @parameter io_backend  | the warehouse - not supplied:
    "!                          zcerp_cl_ewm_mob_wtc_backend (business-api)
    "! @parameter io_settings | where the warehouse process type is set up -
    "!                          not supplied: zcerp_cl_ewm_mob_settings
    METHODS constructor
      IMPORTING
        io_backend  TYPE REF TO zcerp_if_ewm_mob_wtc_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      " the stock items of a product on a bin, read once per roundtrip
      BEGIN OF ty_s_buffer,
        warehouse TYPE string,
        bin       TYPE string,
        product   TYPE string,
        t_item    TYPE zcerp_if_ewm_mob_wtc_backend=>ty_t_item,
      END OF ty_s_buffer.
    TYPES ty_t_buffer TYPE STANDARD TABLE OF ty_s_buffer WITH EMPTY KEY.

    DATA mo_backend  TYPE REF TO zcerp_if_ewm_mob_wtc_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA mt_buffer   TYPE ty_t_buffer.

    " the loose stock items of a product on a bin
    METHODS loose_items
      IMPORTING
        iv_warehouse  TYPE string
        iv_bin        TYPE string
        iv_product    TYPE string
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_wtc_backend=>ty_t_item
      RAISING
        z2ui5_cx_mob_error.

    " the collected value of an object - initial when there is none
    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    " the collected value of an object; raises when it is missing
    METHODS value_need
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    METHODS same
      IMPORTING
        iv_a          TYPE string
        iv_b          TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS quantity_text
      IMPORTING
        iv_quantity   TYPE zcerp_if_ewm_mob_wtc_backend=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

    METHODS post_hu
      IMPORTING
        is_context      TYPE z2ui5_if_mob_types=>ty_s_context
        iv_process_type TYPE string
      RETURNING
        VALUE(result)   TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS post_product
      IMPORTING
        is_context      TYPE z2ui5_if_mob_types=>ty_s_context
        iv_process_type TYPE string
      RETURNING
        VALUE(result)   TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_wtc IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_wtc_backend( ).
    ENDIF.
    mo_settings = io_settings.
    IF mo_settings IS NOT BOUND.
      mo_settings = NEW zcerp_cl_ewm_mob_settings( ).
    ENDIF.

    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-source_bin
                                            iv_object      = z2ui5_if_mob_types=>c_object-source_bin
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                            iv_instruction = `Scan the bin to take the stock from`
                                            io_proposal    = me ) INTO TABLE mt_step.
    " a handling unit or a product: the product step may be scanned ahead,
    " whichever comes first makes the other one unneeded
    INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-source_hu
                                        iv_object      = z2ui5_if_mob_types=>c_object-source_hu
                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                        iv_instruction = `Scan the handling unit or the product to move`
                                        io_logic       = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-product
                                        iv_object      = z2ui5_if_mob_types=>c_object-product
                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                        iv_instruction = `Scan the product to move`
                                        io_logic       = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                            iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                            iv_instruction = `Enter the quantity (&1 on the bin)`
                                            io_proposal    = me
                                            iv_optional    = abap_true ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-dest_bin
                                            iv_object      = z2ui5_if_mob_types=>c_object-dest_bin
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                            iv_instruction = `Scan the destination bin`
                                            io_proposal    = me ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = `Create warehouse task`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 25
                      s_default_profile = VALUE #(
                          t_object = VALUE #( verify     = abap_true
                                              changeable = abap_true
                                              ( object = z2ui5_if_mob_types=>c_object-source_bin )
                                              ( object = z2ui5_if_mob_types=>c_object-source_hu )
                                              ( object = z2ui5_if_mob_types=>c_object-product )
                                              ( object = z2ui5_if_mob_types=>c_object-quantity )
                                              ( object = z2ui5_if_mob_types=>c_object-dest_bin ) )
                          t_step   = VALUE #( ( step  = c_step-product
                                                ahead = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " ad-hoc work: there is nothing to fetch, the worker brings it
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    result-object = iv_object.
    IF iv_object <> z2ui5_if_mob_types=>c_object-quantity.
      " the bins are captured
      RETURN.
    ENDIF.

    " a quantity only for a product - a handling unit moves as a whole
    DATA(lv_product) = value_get( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-product )-value.
    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    IF lv_product IS INITIAL OR lv_bin IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_item) = loose_items( iv_warehouse = is_context-warehouse
                                 iv_bin       = lv_bin
                                 iv_product   = lv_product ).
    IF lines( lt_item ) <> 1.
      RETURN.
    ENDIF.
    result-value = quantity_text( lt_item[ 1 ]-quantity ).
    result-unit  = lt_item[ 1 ]-unit.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_instruction.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_is_needed.

    CASE iv_step.
      WHEN c_step-source_hu.
        result = xsdbool( value_get( is_context = is_context
                                     iv_object  = z2ui5_if_mob_types=>c_object-product )-value IS INITIAL ).
      WHEN c_step-product.
        result = xsdbool( value_get( is_context = is_context
                                     iv_object  = z2ui5_if_mob_types=>c_object-source_hu )-value IS INITIAL ).
    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_on_token.

    DATA(lv_value) = condense( is_token-value ).
    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    IF lv_value IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.
    IF lv_bin IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Scan the source bin first`.
      RETURN.
    ENDIF.

    CASE iv_step.

      WHEN c_step-source_hu.
        " the handling unit has to be on the source bin
        TRY.
            DATA(lv_hu_bin) = mo_backend->read_hu_bin( iv_warehouse = is_context-warehouse
                                                       iv_hu        = lv_value ).
          CATCH z2ui5_cx_mob_error INTO DATA(lx_hu).
            result-status  = z2ui5_if_mob_types=>c_step_status-error.
            result-message = lx_hu->get_text( ).
            RETURN.
        ENDTRY.
        IF same( iv_a = lv_hu_bin
                 iv_b = lv_bin ) = abap_false.
          result-status  = z2ui5_if_mob_types=>c_step_status-error.
          result-message = |Handling unit { lv_value } is on bin { lv_hu_bin }, not on { lv_bin }|.
          RETURN.
        ENDIF.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = lv_value.

      WHEN c_step-product.
        DATA(lt_item) = loose_items( iv_warehouse = is_context-warehouse
                                     iv_bin       = lv_bin
                                     iv_product   = lv_value ).
        CASE lines( lt_item ).
          WHEN 0.
            result-status  = z2ui5_if_mob_types=>c_step_status-error.
            result-message = |Product { lv_value } does not lie loose on bin { lv_bin } - | &&
                             |stock in a handling unit moves with its handling unit|.
          WHEN 1.
            result-status = z2ui5_if_mob_types=>c_step_status-done.
            result-value  = lt_item[ 1 ]-product.
          WHEN OTHERS.
            result-status  = z2ui5_if_mob_types=>c_step_status-error.
            result-message = |Product { lv_value } lies on bin { lv_bin } in { lines( lt_item ) } stock items | &&
                             |(batches or stock types) - this process cannot tell them apart|.
        ENDCASE.

      WHEN OTHERS.
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text = |Step { iv_step } is not a step of process { c_id }|.

    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA(lv_process_type) = mo_settings->get_parameter( iv_warehouse = is_context-warehouse
                                                        iv_process   = c_id
                                                        iv_name      = z2ui5_if_mob_settings=>c_parameter-process_type ).
    IF lv_process_type IS INITIAL.
      result-is_error = abap_true.
      INSERT |No warehouse process type is set up for ad-hoc warehouse tasks in warehouse { is_context-warehouse } - nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(lv_source) = value_need( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-source_bin ).
    DATA(lv_dest) = value_need( is_context = is_context
                                iv_object  = z2ui5_if_mob_types=>c_object-dest_bin ).
    IF same( iv_a = lv_source
             iv_b = lv_dest ) = abap_true.
      result-is_error = abap_true.
      INSERT |The destination bin { lv_dest } is the source bin - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    IF value_get( is_context = is_context
                  iv_object  = z2ui5_if_mob_types=>c_object-source_hu )-value IS NOT INITIAL.
      result = post_hu( is_context      = is_context
                        iv_process_type = lv_process_type ).
    ELSE.
      result = post_product( is_context      = is_context
                             iv_process_type = lv_process_type ).
    ENDIF.

  ENDMETHOD.

  METHOD post_hu.

    DATA(lv_hu) = value_need( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_hu ).
    DATA(lv_source) = value_need( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-source_bin ).
    DATA(lv_dest) = value_need( is_context = is_context
                                iv_object  = z2ui5_if_mob_types=>c_object-dest_bin ).
    DATA(lv_group) = |Handling unit { lv_hu }|.

    " where is it now - on the destination it is moved already
    DATA(lv_now) = mo_backend->read_hu_bin( iv_warehouse = is_context-warehouse
                                            iv_hu        = lv_hu ).
    IF same( iv_a = lv_now
             iv_b = lv_dest ) = abap_true.
      INSERT |Handling unit { lv_hu } already is on bin { lv_dest } - nothing posted| INTO TABLE result-t_message.
      result-t_display = VALUE #( ( group = lv_group
                                    label = `Storage bin`
                                    value = lv_now ) ).
      RETURN.
    ENDIF.
    IF same( iv_a = lv_now
             iv_b = lv_source ) = abap_false.
      result-is_error = abap_true.
      INSERT |Handling unit { lv_hu } is no longer on bin { lv_source } but on { lv_now } - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(lt_task) = mo_backend->read_open_tasks( iv_warehouse = is_context-warehouse
                                                 iv_hu        = lv_hu ).
    IF lt_task IS NOT INITIAL.
      result-is_error = abap_true.
      INSERT |Handling unit { lv_hu } has open warehouse tasks ({ concat_lines_of( table = lt_task
                                                                                  sep   = `, ` ) }) - | &&
             |they have to be confirmed or cancelled first. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(ls_move) = mo_backend->move_hu( iv_warehouse    = is_context-warehouse
                                         iv_hu           = lv_hu
                                         iv_process_type = iv_process_type
                                         iv_dest_bin     = lv_dest ).
    result-is_error  = ls_move-is_error.
    result-t_message = ls_move-t_message.
    IF ls_move-is_error = abap_true.
      RETURN.
    ENDIF.

    INSERT |Handling unit { lv_hu } moved from { lv_source } to { lv_dest } (warehouse task { ls_move-task })| INTO TABLE result-t_message.
    result-t_display = VALUE #( group = lv_group
                                ( label = `From bin`       value = lv_source )
                                ( label = `To bin`         value = lv_dest )
                                ( label = `Warehouse task` value = ls_move-task ) ).

  ENDMETHOD.

  METHOD post_product.

    DATA lv_quantity TYPE zcerp_if_ewm_mob_wtc_backend=>ty_quantity.

    DATA(lv_source) = value_need( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-source_bin ).
    DATA(lv_dest) = value_need( is_context = is_context
                                iv_object  = z2ui5_if_mob_types=>c_object-dest_bin ).
    DATA(lv_product) = value_need( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-product ).
    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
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
          text = `Enter a quantity greater than zero - nothing posted`.
    ENDIF.

    " read again from the database: what an earlier attempt moved is gone
    DATA(lt_item) = loose_items( iv_warehouse = is_context-warehouse
                                 iv_bin       = lv_source
                                 iv_product   = lv_product
                                 iv_fresh     = abap_true ).
    IF lines( lt_item ) <> 1.
      result-is_error = abap_true.
      INSERT COND #( WHEN lt_item IS INITIAL
                     THEN |Product { lv_product } is no longer on bin { lv_source } - the task may be posted already. Nothing posted|
                     ELSE |Product { lv_product } lies on bin { lv_source } in { lines( lt_item ) } stock items now. Nothing posted| )
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(ls_item) = lt_item[ 1 ].
    DATA(lv_unit) = to_upper( condense( ls_quantity-unit ) ).
    IF lv_unit IS INITIAL.
      lv_unit = ls_item-unit.
    ENDIF.
    IF lv_unit <> to_upper( ls_item-unit ).
      result-is_error = abap_true.
      INSERT |Unit { lv_unit } is not the unit { ls_item-unit } of the stock - units are not converted. Nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF ls_item-quantity < lv_quantity.
      result-is_error = abap_true.
      INSERT |Only { quantity_text( ls_item-quantity ) } { ls_item-unit } of product { lv_product } are left on bin { lv_source } - | &&
             |the task may be posted already. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(ls_move) = mo_backend->move_product( iv_warehouse = is_context-warehouse
                                              is_move      = VALUE #( process_type = iv_process_type
                                                                      product      = lv_product
                                                                      batch        = ls_item-batch
                                                                      quantity     = lv_quantity
                                                                      unit         = ls_item-unit
                                                                      source_bin   = lv_source
                                                                      dest_bin     = lv_dest ) ).
    result-is_error  = ls_move-is_error.
    result-t_message = ls_move-t_message.
    IF ls_move-is_error = abap_true.
      RETURN.
    ENDIF.

    INSERT |{ quantity_text( lv_quantity ) } { ls_item-unit } of product { lv_product } moved from { lv_source } to { lv_dest } | &&
           |(warehouse task { ls_move-task })| INTO TABLE result-t_message.
    result-t_display = VALUE #( group = |Product { lv_product }|
                                ( label = `From bin`       value = lv_source )
                                ( label = `To bin`         value = lv_dest )
                                ( label = `Moved`          value = quantity_text( lv_quantity ) unit = ls_item-unit )
                                ( label = `Warehouse task` value = ls_move-task ) ).

  ENDMETHOD.

  METHOD loose_items.

    DATA(lv_bin)     = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_bin ) ).
    DATA(lv_product) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_product ) ).

    READ TABLE mt_buffer INTO DATA(ls_buffer)
         WITH KEY warehouse = iv_warehouse
                  bin       = lv_bin
                  product   = lv_product.
    IF sy-subrc <> 0 OR iv_fresh = abap_true.
      ls_buffer = VALUE #( warehouse = iv_warehouse
                           bin       = lv_bin
                           product   = lv_product
                           t_item    = mo_backend->read_items( iv_warehouse = iv_warehouse
                                                               iv_bin       = iv_bin
                                                               iv_product   = iv_product ) ).
      DELETE mt_buffer WHERE warehouse = iv_warehouse AND bin = lv_bin AND product = lv_product.
      INSERT ls_buffer INTO TABLE mt_buffer.
    ENDIF.

    LOOP AT ls_buffer-t_item INTO DATA(ls_item) WHERE hu IS INITIAL.
      INSERT ls_item INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO result WITH KEY object = iv_object.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD value_need.

    result = condense( value_get( is_context = is_context
                                  iv_object  = iv_object )-value ).
    IF result IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |{ iv_object } is not scanned - nothing posted|.
    ENDIF.

  ENDMETHOD.

  METHOD same.

    result = xsdbool( iv_a IS NOT INITIAL
                  AND to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_a ) ) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_b ) ) ).

  ENDMETHOD.

  METHOD quantity_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = iv_quantity
                                                                          sep_decimal = '.' ).

  ENDMETHOD.

ENDCLASS.
