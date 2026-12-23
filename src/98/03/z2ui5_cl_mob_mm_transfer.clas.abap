"! <p class="shorttext synchronized" lang="en">Mobile SDK apps MM - transfer to a storage location</p>
"!
"! A goods movement of several items: the worker scans the receiving
"! storage location once, then a material and its quantity per item, and
"! posts with F4 - one material document for all items.
"!
"! Three standard steps (z2ui5_cl_mob_step_verify). Material and quantity
"! are item steps: the flow keeps them as one item and opens them again
"! (z2ui5_if_mob_types=>ty_s_context-t_item). One label that holds a GTIN and
"! a quantity makes an item with one scan.
"!
"! The checks only the system can make come through z2ui5_if_mob_check: the
"! storage location exists and is not the one the goods come from, the
"! plant keeps the material, and the quantity - together with the items
"! already taken - is in stock. Plant, movement and the storage location
"! the goods are taken from are set up in the application
"! (z2ui5_if_mob_mm_backend). No warehouse number is asked for.
CLASS z2ui5_cl_mob_mm_transfer DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_check.

    CONSTANTS c_id TYPE string VALUE `MM_TRANSFER`.

    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO z2ui5_if_mob_mm_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " a quantity: up to 12 digits before and 3 after the decimal point
    TYPES ty_quantity TYPE p LENGTH 8 DECIMALS 3.

    DATA mo_backend TYPE REF TO z2ui5_if_mob_mm_backend.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.

    METHODS check_sloc
      IMPORTING
        is_value      TYPE z2ui5_if_mob_types=>ty_s_value
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_check=>ty_s_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS check_product
      IMPORTING
        is_value      TYPE z2ui5_if_mob_types=>ty_s_value
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_check=>ty_s_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS check_quantity
      IMPORTING
        is_value      TYPE z2ui5_if_mob_types=>ty_s_value
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_check=>ty_s_result
      RAISING
        z2ui5_cx_mob_error.

    " the stock of the product that the items taken so far leave over
    METHODS available
      IMPORTING
        is_stock      TYPE z2ui5_if_mob_mm_backend=>ty_s_stock
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE ty_quantity.

    " the items of the work as the system takes them
    METHODS items
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_mm_backend=>ty_t_item.

    " a quantity in plain notation, without zeros nobody entered
    METHODS quantity_text
      IMPORTING
        iv_quantity   TYPE ty_quantity
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS z2ui5_cl_mob_mm_transfer IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = `DEST_SLOC`
                                         iv_object      = z2ui5_if_mob_mm_backend=>c_object_dest_sloc
                                         it_kind        = VALUE #( ( z2ui5_if_mob_mm_backend=>c_kind_sloc ) )
                                         iv_instruction = `Scan the receiving storage location`
                                         iv_label       = `Receiving storage location`
                                         io_proposal    = me
                                         io_check       = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = `PRODUCT`
                                         iv_object      = z2ui5_if_mob_types=>c_object-product
                                         it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                         iv_instruction = `Scan the material`
                                         iv_label       = `Material`
                                         io_proposal    = me
                                         iv_item        = abap_true
                                         io_check       = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = `QUANTITY`
                                         iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                         it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                         iv_instruction = `Enter the quantity`
                                         iv_label       = `Quantity`
                                         io_proposal    = me
                                         iv_item        = abap_true
                                         io_check       = me ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      title             = `Transfer to storage location`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      area              = z2ui5_if_mob_mm_backend=>c_area
                      sort              = 40
                      s_default_profile = VALUE #(
                          t_object = VALUE #( ( object     = z2ui5_if_mob_mm_backend=>c_object_dest_sloc
                                                verify     = abap_true
                                                changeable = abap_true )
                                              ( object     = z2ui5_if_mob_types=>c_object-product
                                                verify     = abap_true
                                                changeable = abap_true )
                                              ( object     = z2ui5_if_mob_types=>c_object-quantity
                                                verify     = abap_true
                                                changeable = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " the worker decides what is moved - but where nothing is set up
    " nothing can be posted, and the app says so before the first scan
    mo_backend->setup_read( ).
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    " nothing is proposed
    result-object = iv_object.

  ENDMETHOD.

  METHOD z2ui5_if_mob_check~check_value.

    CASE iv_object.
      WHEN z2ui5_if_mob_mm_backend=>c_object_dest_sloc.
        result = check_sloc( is_value ).
      WHEN z2ui5_if_mob_types=>c_object-product.
        result = check_product( is_value   = is_value
                                is_context = is_context ).
      WHEN z2ui5_if_mob_types=>c_object-quantity.
        result = check_quantity( is_value   = is_value
                                 is_context = is_context ).
    ENDCASE.

  ENDMETHOD.

  METHOD check_sloc.

    DATA(lv_sloc)  = to_upper( condense( is_value-value ) ).
    DATA(ls_setup) = mo_backend->setup_read( ).

    IF mo_backend->sloc_exists( lv_sloc ) = abap_false.
      result = VALUE #( refused = abap_true
                        message = |Storage location { lv_sloc } is not known in plant { ls_setup-plant }| ).
      RETURN.
    ENDIF.
    IF lv_sloc = ls_setup-source_sloc.
      result = VALUE #( refused = abap_true
                        message = |The goods are taken from storage location { lv_sloc } - scan another one| ).
      RETURN.
    ENDIF.
    result = VALUE #( value   = lv_sloc
                      message = |From storage location { ls_setup-source_sloc } to { lv_sloc }| ).

  ENDMETHOD.

  METHOD check_product.

    DATA(lv_product) = to_upper( condense( is_value-value ) ).
    DATA(ls_setup)   = mo_backend->setup_read( ).
    DATA(ls_stock)   = mo_backend->stock_read( lv_product ).

    IF ls_stock-product IS INITIAL.
      result = VALUE #( refused = abap_true
                        message = |Material { lv_product } is not kept in plant { ls_setup-plant }| ).
      RETURN.
    ENDIF.
    DATA(lv_available) = available( is_stock   = ls_stock
                                    is_context = is_context ).
    IF lv_available <= 0.
      result = VALUE #( refused = abap_true
                        message = |Nothing of material { ls_stock-product } is left in storage location { ls_setup-source_sloc }| ).
      RETURN.
    ENDIF.
    result = VALUE #( value   = ls_stock-product
                      message = condense( |{ ls_stock-product } { ls_stock-product_text }| )
                             && |: { quantity_text( lv_available ) } { ls_stock-unit } in { ls_setup-source_sloc }| ).

  ENDMETHOD.

  METHOD check_quantity.

    DATA lv_quantity TYPE ty_quantity.

    DATA(lv_product) = VALUE #( is_context-t_value[ object = z2ui5_if_mob_types=>c_object-product ]-value OPTIONAL ).
    IF lv_product IS INITIAL.
      result = VALUE #( refused = abap_true
                        message = `Scan the material first` ).
      RETURN.
    ENDIF.
    DATA(ls_setup) = mo_backend->setup_read( ).
    DATA(ls_stock) = mo_backend->stock_read( lv_product ).

    " units are not converted: that needs the material master
    DATA(lv_unit) = to_upper( condense( is_value-unit ) ).
    IF lv_unit IS NOT INITIAL AND lv_unit <> ls_stock-unit.
      result = VALUE #( refused = abap_true
                        message = |Material { lv_product } is kept in { ls_stock-unit }, not in { lv_unit }| ).
      RETURN.
    ENDIF.

    lv_quantity = is_value-value.
    DATA(lv_available) = available( is_stock   = ls_stock
                                    is_context = is_context ).
    IF lv_quantity > lv_available.
      result = VALUE #( refused = abap_true
                        message = |Only { quantity_text( lv_available ) } { ls_stock-unit } of material { lv_product }|
                               && | are left in storage location { ls_setup-source_sloc }| ).
      RETURN.
    ENDIF.
    result = VALUE #( value = quantity_text( lv_quantity )
                      unit  = ls_stock-unit ).

  ENDMETHOD.

  METHOD available.

    DATA lv_taken TYPE ty_quantity.

    result = is_stock-quantity.
    LOOP AT items( is_context ) INTO DATA(ls_item) WHERE product = is_stock-product.
      lv_taken = ls_item-quantity.
      result = result - lv_taken.
    ENDLOOP.

  ENDMETHOD.

  METHOD items.

    LOOP AT is_context-t_item INTO DATA(ls_item).
      DATA(ls_quantity) = VALUE #( ls_item-t_value[ object = z2ui5_if_mob_types=>c_object-quantity ] OPTIONAL ).
      INSERT VALUE #( product  = VALUE #( ls_item-t_value[ object = z2ui5_if_mob_types=>c_object-product ]-value OPTIONAL )
                      quantity = ls_quantity-value
                      unit     = ls_quantity-unit ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA(lv_dest) = VALUE #( is_context-t_value[ object = z2ui5_if_mob_mm_backend=>c_object_dest_sloc ]-value OPTIONAL ).
    DATA(lt_item) = items( is_context ).
    IF lv_dest IS INITIAL OR lt_item IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `The storage location and at least one item are needed - nothing posted`.
    ENDIF.

    DATA(ls_setup) = mo_backend->setup_read( ).
    TRY.
        DATA(lv_document) = mo_backend->transfer_post( iv_dest_sloc = lv_dest
                                                       it_item      = lt_item
                                                       iv_attempt   = is_context-attempt_id ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        " all or nothing: the items stay with the worker
        result-is_error = abap_true.
        INSERT |{ lx_error->get_text( ) } - nothing posted| INTO TABLE result-t_message.
        RETURN.
    ENDTRY.

    DATA(lv_group) = |Material document { lv_document }|.
    INSERT |Material document { lv_document }: { lines( lt_item ) } item(s) from { ls_setup-source_sloc } to { lv_dest }| INTO TABLE result-t_message.
    INSERT VALUE #( group = lv_group
                    label = `Storage location`
                    value = |{ ls_setup-source_sloc } to { lv_dest }| ) INTO TABLE result-t_display.
    LOOP AT lt_item INTO DATA(ls_item).
      INSERT VALUE #( group = lv_group
                      label = ls_item-product
                      value = ls_item-quantity
                      unit  = ls_item-unit ) INTO TABLE result-t_display.
    ENDLOOP.

  ENDMETHOD.

  METHOD quantity_text.

    result = condense( |{ iv_quantity }| ).
    WHILE result CA `.` AND ( substring( val = result
                                         off = strlen( result ) - 1 ) = `0`
                           OR substring( val = result
                                         off = strlen( result ) - 1 ) = `.` ).
      result = substring( val = result
                          len = strlen( result ) - 1 ).
    ENDWHILE.

  ENDMETHOD.

ENDCLASS.
