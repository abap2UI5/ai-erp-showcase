"! Process "Change stock type" - the posting change of stock on its bin,
"! e.g. free stock to quality inspection or to blocked stock (build plan
"! EWM-13). The worker scans the bin, a handling unit on it if the stock
"! is packed, the product, the quantity and the new stock type. The posting
"! changes the stock type where the stock lies; nothing moves.
"!
"! The stock types a worker may choose are set up per warehouse: the value
"! STOCK_TYPES of the process STOCK_CHANGE, a comma separated list
"! (z2ui5_if_mob_settings, on a system the table zcerp_ewm_mob_par) -
"! not set up: F2 (unrestricted), Q4 (quality inspection) and B6 (blocked).
"!
"! The stock has to be one stock item: the product on the bin, or in the
"! handling unit scanned, in one batch and one stock type. Serial numbers
"! are not handled.
"!
"! Protection against a repeated posting: the posting reads the stock
"! again - when the quantity is in the new stock type already and no longer
"! in the old one, nothing is posted a second time. The backend is reached
"! through zcerp_if_ewm_mob_chg_backend only. Nothing of it has run on an
"! ERP system.
CLASS zcerp_cl_ewm_mob_chg DEFINITION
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
        stock_type TYPE string VALUE `STOCK_TYPE`,
      END OF c_step.

    "! the id of the process
    CONSTANTS c_id TYPE string VALUE `STOCK_CHANGE`.
    "! the object the new stock type is kept under
    CONSTANTS c_object_stock_type TYPE string VALUE `STOCK_TYPE`.
    "! the setting with the stock types a worker may choose
    CONSTANTS c_parameter_stock_types TYPE string VALUE `STOCK_TYPES`.

    "! @parameter io_backend  | the warehouse - not supplied:
    "!                          zcerp_cl_ewm_mob_chg_backend (business-api)
    "! @parameter io_settings | where the stock types are set up -
    "!                          not supplied: zcerp_cl_ewm_mob_settings
    METHODS constructor
      IMPORTING
        io_backend  TYPE REF TO zcerp_if_ewm_mob_chg_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      " the stock items of a product on a bin, read once per roundtrip
      BEGIN OF ty_s_buffer,
        warehouse TYPE string,
        bin       TYPE string,
        product   TYPE string,
        t_item    TYPE zcerp_if_ewm_mob_chg_backend=>ty_t_item,
      END OF ty_s_buffer.
    TYPES ty_t_buffer TYPE STANDARD TABLE OF ty_s_buffer WITH EMPTY KEY.

    DATA mo_backend  TYPE REF TO zcerp_if_ewm_mob_chg_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA mt_buffer   TYPE ty_t_buffer.

    " the stock items of the product on the bin, in the handling unit when
    " one is given
    METHODS items
      IMPORTING
        iv_warehouse  TYPE string
        iv_bin        TYPE string
        iv_product    TYPE string
        iv_hu         TYPE string
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_chg_backend=>ty_t_item
      RAISING
        z2ui5_cx_mob_error.

    " the items of the work so far: bin, handling unit, product
    METHODS context_items
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_chg_backend=>ty_t_item
      RAISING
        z2ui5_cx_mob_error.

    " the stock types a worker may choose in the warehouse
    METHODS stock_types
      IMPORTING
        iv_warehouse  TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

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
        iv_quantity   TYPE zcerp_if_ewm_mob_chg_backend=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_chg IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_chg_backend( ).
    ENDIF.
    mo_settings = io_settings.
    IF mo_settings IS NOT BOUND.
      mo_settings = NEW zcerp_cl_ewm_mob_settings( ).
    ENDIF.

    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-source_bin
                                            iv_object      = z2ui5_if_mob_types=>c_object-source_bin
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                            iv_instruction = `Scan the bin the stock lies on`
                                            io_proposal    = me ) INTO TABLE mt_step.
    " the handling unit only when the stock is packed - a product scanned
    " first makes it unneeded
    INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-source_hu
                                        iv_object      = z2ui5_if_mob_types=>c_object-source_hu
                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                        iv_instruction = `Scan the handling unit, or the product when it lies loose`
                                        io_logic       = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-product
                                        iv_object      = z2ui5_if_mob_types=>c_object-product
                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                        iv_instruction = `Scan the product`
                                        io_logic       = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                            iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                            iv_instruction = `Enter the quantity to change (&1 in stock)`
                                            io_proposal    = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-stock_type
                                        iv_object      = c_object_stock_type
                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) )
                                        iv_instruction = `Enter the new stock type`
                                        io_logic       = me ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = `Change stock type`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 55
                      s_default_profile = VALUE #(
                          t_object = VALUE #( verify     = abap_true
                                              changeable = abap_true
                                              ( object = z2ui5_if_mob_types=>c_object-source_bin )
                                              ( object = z2ui5_if_mob_types=>c_object-source_hu )
                                              ( object = z2ui5_if_mob_types=>c_object-product )
                                              ( object = z2ui5_if_mob_types=>c_object-quantity )
                                              ( object = c_object_stock_type ) )
                          t_step   = VALUE #( ( step  = c_step-product
                                                ahead = abap_true ) ) ) ).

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
    IF iv_object <> z2ui5_if_mob_types=>c_object-quantity
        OR value_get( is_context = is_context
                      iv_object  = z2ui5_if_mob_types=>c_object-product )-value IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_item) = context_items( is_context ).
    IF lines( lt_item ) <> 1.
      RETURN.
    ENDIF.
    result-value = quantity_text( lt_item[ 1 ]-quantity ).
    result-unit  = lt_item[ 1 ]-unit.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_instruction.

    IF iv_step <> c_step-stock_type.
      RETURN.
    ENDIF.
    DATA(lt_item) = context_items( is_context ).
    DATA(lv_now) = COND #( WHEN lines( lt_item ) = 1 THEN | - now { lt_item[ 1 ]-cat }| ).
    result = |Enter the new stock type ({ concat_lines_of( table = stock_types( is_context-warehouse )
                                                           sep   = `, ` ) }){ lv_now }|.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_is_needed.

    IF iv_step = c_step-source_hu.
      result = xsdbool( value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-product )-value IS INITIAL ).
    ELSE.
      result = abap_true.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_on_token.

    DATA(lv_value) = to_upper( condense( is_token-value ) ).
    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    result-status = z2ui5_if_mob_types=>c_step_status-error.
    IF lv_value IS INITIAL.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.
    IF lv_bin IS INITIAL.
      result-message = `Scan the bin first`.
      RETURN.
    ENDIF.

    CASE iv_step.

      WHEN c_step-source_hu.
        TRY.
            DATA(lv_hu_bin) = mo_backend->read_hu_bin( iv_warehouse = is_context-warehouse
                                                       iv_hu        = lv_value ).
          CATCH z2ui5_cx_mob_error INTO DATA(lx_hu).
            result-message = lx_hu->get_text( ).
            RETURN.
        ENDTRY.
        IF same( iv_a = lv_hu_bin
                 iv_b = lv_bin ) = abap_false.
          result-message = |Handling unit { lv_value } is on bin { lv_hu_bin }, not on { lv_bin }|.
          RETURN.
        ENDIF.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = lv_value.

      WHEN c_step-product.
        DATA(lv_hu) = value_get( is_context = is_context
                                 iv_object  = z2ui5_if_mob_types=>c_object-source_hu )-value.
        DATA(lt_item) = items( iv_warehouse = is_context-warehouse
                               iv_bin       = lv_bin
                               iv_product   = lv_value
                               iv_hu        = lv_hu ).
        DATA(lv_where) = COND string( WHEN lv_hu IS INITIAL THEN |on bin { lv_bin }| ELSE |in handling unit { lv_hu }| ).
        CASE lines( lt_item ).
          WHEN 0.
            result-message = |Product { lv_value } is not { lv_where }|.
          WHEN 1.
            result-status = z2ui5_if_mob_types=>c_step_status-done.
            result-value  = lt_item[ 1 ]-product.
          WHEN OTHERS.
            result-message = |Product { lv_value } is { lv_where } in { lines( lt_item ) } stock items | &&
                             |(handling units, batches or stock types) - scan the handling unit first|.
        ENDCASE.

      WHEN c_step-stock_type.
        DATA(lt_type) = stock_types( is_context-warehouse ).
        IF NOT line_exists( lt_type[ table_line = lv_value ] ).
          result-message = |Stock type { lv_value } may not be chosen here - choose one of | &&
                           |{ concat_lines_of( table = lt_type sep = `, ` ) }|.
          RETURN.
        ENDIF.
        lt_item = context_items( is_context ).
        IF lines( lt_item ) = 1 AND lt_item[ 1 ]-cat = lv_value.
          result-message = |The stock is in stock type { lv_value } already|.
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

    DATA lv_quantity TYPE zcerp_if_ewm_mob_chg_backend=>ty_quantity.

    DATA(lv_bin) = value_need( is_context = is_context
                               iv_object  = z2ui5_if_mob_types=>c_object-source_bin ).
    DATA(lv_product) = value_need( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-product ).
    DATA(lv_cat) = to_upper( value_need( is_context = is_context
                                         iv_object  = c_object_stock_type ) ).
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

    " read again from the database: what an earlier attempt changed is in
    " the new stock type now
    DATA(lt_all) = context_items( is_context = is_context
                                  iv_fresh   = abap_true ).
    DATA(lt_item) = VALUE zcerp_if_ewm_mob_chg_backend=>ty_t_item( FOR ls_all IN lt_all WHERE ( cat <> lv_cat ) ( ls_all ) ).
    IF lt_item IS INITIAL.
      IF lt_all IS INITIAL.
        result-is_error = abap_true.
        INSERT |Product { lv_product } is no longer on bin { lv_bin } - nothing posted| INTO TABLE result-t_message.
      ELSE.
        INSERT |The stock of product { lv_product } is in stock type { lv_cat } already - the change may be posted already. | &&
               |Nothing posted| INTO TABLE result-t_message.
      ENDIF.
      RETURN.
    ENDIF.
    IF lines( lt_item ) > 1.
      result-is_error = abap_true.
      INSERT |Product { lv_product } is on bin { lv_bin } in { lines( lt_item ) } stock items now. Nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(ls_item) = lt_item[ 1 ].
    DATA(lv_unit) = to_upper( condense( ls_quantity-unit ) ).
    IF lv_unit IS NOT INITIAL AND lv_unit <> to_upper( ls_item-unit ).
      result-is_error = abap_true.
      INSERT |Unit { lv_unit } is not the unit { ls_item-unit } of the stock - units are not converted. Nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF ls_item-quantity < lv_quantity.
      result-is_error = abap_true.
      INSERT |Only { quantity_text( ls_item-quantity ) } { ls_item-unit } of product { lv_product } are in stock type | &&
             |{ ls_item-cat } - the change may be posted already. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(ls_change) = mo_backend->change( iv_warehouse = is_context-warehouse
                                          is_item      = ls_item
                                          iv_quantity  = lv_quantity
                                          iv_cat       = lv_cat ).
    result-is_error  = ls_change-is_error.
    result-t_message = ls_change-t_message.
    IF ls_change-is_error = abap_true.
      RETURN.
    ENDIF.

    INSERT |{ quantity_text( lv_quantity ) } { ls_item-unit } of product { lv_product } changed from stock type | &&
           |{ ls_item-cat } to { lv_cat } (document { ls_change-document })| INTO TABLE result-t_message.
    result-t_display = VALUE #( group = |Product { lv_product }|
                                ( label = `Storage bin`    value = lv_bin )
                                ( label = `Handling unit`  value = ls_item-hu )
                                ( label = `Quantity`       value = quantity_text( lv_quantity ) unit = ls_item-unit )
                                ( label = `From stock type` value = ls_item-cat )
                                ( label = `To stock type`  value = lv_cat )
                                ( label = `Document`       value = ls_change-document ) ).
    DELETE result-t_display WHERE value IS INITIAL.

  ENDMETHOD.

  METHOD context_items.

    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    DATA(lv_product) = value_get( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-product )-value.
    IF lv_bin IS INITIAL OR lv_product IS INITIAL.
      RETURN.
    ENDIF.
    result = items( iv_warehouse = is_context-warehouse
                    iv_bin       = lv_bin
                    iv_product   = lv_product
                    iv_hu        = value_get( is_context = is_context
                                              iv_object  = z2ui5_if_mob_types=>c_object-source_hu )-value
                    iv_fresh     = iv_fresh ).

  ENDMETHOD.

  METHOD items.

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

    LOOP AT ls_buffer-t_item INTO DATA(ls_item).
      IF iv_hu IS INITIAL OR same( iv_a = ls_item-hu
                                   iv_b = iv_hu ) = abap_true.
        INSERT ls_item INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD stock_types.

    DATA(lv_list) = mo_settings->get_parameter( iv_warehouse = iv_warehouse
                                                iv_process   = c_id
                                                iv_name      = c_parameter_stock_types ).
    IF lv_list IS INITIAL.
      lv_list = `F2,Q4,B6`.
    ENDIF.
    SPLIT to_upper( lv_list ) AT `,` INTO TABLE DATA(lt_raw).
    LOOP AT lt_raw INTO DATA(lv_raw).
      lv_raw = condense( lv_raw ).
      IF lv_raw IS NOT INITIAL.
        INSERT lv_raw INTO TABLE result.
      ENDIF.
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
