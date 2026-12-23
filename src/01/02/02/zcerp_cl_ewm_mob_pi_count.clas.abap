"! Process "Physical inventory count" (id PI_COUNT, kind POSTING): the
"! worker scans a storage bin, then a product and its quantity, or a
"! handling unit they found complete, and the count is entered in the EWM
"! physical inventory document of the bin.
"! <ul>
"! <li>the bin step takes a bin only when an active document item counts
"! it - otherwise "No open count for this bin"</li>
"! <li>a counted handling unit replaces product and quantity; it may be
"! scanned while the product is asked for (scan ahead in the default
"! profile)</li>
"! <li>nothing is proposed: the count is blind</li>
"! <li>post( ) reads the items of the bin again and counts the item of the
"! counted product (or handling unit), else the item of the whole bin. An
"! item that is already counted is reported and not counted again - so a
"! repeated posting never counts twice</li>
"! </ul>
"! Every read of the backend goes through one zcerp_cl_ewm_mob_pi_reader per
"! instance: a bin is read once per roundtrip. Create the instance per
"! roundtrip. Not confirmed on a system - business-api itself is not.
CLASS zcerp_cl_ewm_mob_pi_count DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.

    CONSTANTS:
      "! the ids of the steps
      BEGIN OF c_step,
        bin      TYPE string VALUE `BIN`,
        product  TYPE string VALUE `PRODUCT`,
        hu       TYPE string VALUE `HU`,
        quantity TYPE string VALUE `QUANTITY`,
      END OF c_step.

    "! @parameter io_backend | the warehouse - not supplied: EWM through
    "!                         business-api (zcerp_cl_ewm_mob_pi_backend)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_ewm_mob_pi_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_reader TYPE REF TO zcerp_cl_ewm_mob_pi_reader.
    DATA mt_step   TYPE z2ui5_if_mob_process=>ty_t_step.

    " the collected value of an object
    METHODS collected
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    " the items that a count of this product or handling unit belongs to
    METHODS candidates
      IMPORTING
        it_item       TYPE zcerp_if_ewm_mob_pi_backend=>ty_t_item
        is_count      TYPE zcerp_if_ewm_mob_pi_backend=>ty_s_count
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_pi_backend=>ty_t_item.

    " what was counted, for the worker
    METHODS display
      IMPORTING
        iv_bin        TYPE string
        is_item       TYPE zcerp_if_ewm_mob_pi_backend=>ty_s_item
        is_count      TYPE zcerp_if_ewm_mob_pi_backend=>ty_s_count
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_display.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_pi_count IMPLEMENTATION.

  METHOD constructor.

    DATA(lo_backend) = io_backend.
    IF lo_backend IS NOT BOUND.
      lo_backend = NEW zcerp_cl_ewm_mob_pi_backend( ).
    ENDIF.
    mo_reader = NEW #( lo_backend ).

    mt_step = VALUE #(
        ( NEW zcerp_cl_ewm_mob_pi_step_bin( mo_reader ) )
        ( NEW zcerp_cl_ewm_mob_pi_step_or(
              io_step   = NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-product
                                                                   iv_object      = z2ui5_if_mob_types=>c_object-product
                                                                   it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                                                   iv_instruction = `Scan the product or the handling unit`
                                                                   io_proposal    = me )
              iv_unless = z2ui5_if_mob_types=>c_object-source_hu ) )
        ( NEW zcerp_cl_ewm_mob_pi_step_or(
              io_step   = NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-hu
                                                                                         iv_object      = z2ui5_if_mob_types=>c_object-source_hu
                                                                                         it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                                                                         iv_instruction = `Scan the handling unit`
                                                                                         io_proposal    = me )
              iv_unless = z2ui5_if_mob_types=>c_object-product
              iv_after  = z2ui5_if_mob_types=>c_object-source_bin ) )
        ( NEW zcerp_cl_ewm_mob_pi_step_or(
              io_step   = NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                                                                                                        iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                                                                                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                                                                                                        iv_instruction = `Enter the counted quantity`
                                                                                                                        io_proposal    = me )
              iv_unless = z2ui5_if_mob_types=>c_object-source_hu ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = `PI_COUNT`
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = `Physical inventory count`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 40
                      " the handling unit is offered while the product is asked for
                      s_default_profile = VALUE #( t_step = VALUE #( ( step  = c_step-hu
                                                                                ahead = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " the worker chooses the bin: there is no work to fetch, the bin step
    " finds the document
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    " a blind count: nothing is proposed, every step captures
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA(lv_bin) = collected( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    DATA(ls_quantity) = collected( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    DATA(ls_count) = VALUE zcerp_if_ewm_mob_pi_backend=>ty_s_count(
                         product  = collected( is_context = is_context
                                               iv_object  = z2ui5_if_mob_types=>c_object-product )-value
                         hu       = collected( is_context = is_context
                                               iv_object  = z2ui5_if_mob_types=>c_object-source_hu )-value
                         quantity = ls_quantity-value
                         unit     = ls_quantity-unit ).

    IF lv_bin IS INITIAL OR ( ls_count-product IS INITIAL AND ls_count-hu IS INITIAL ).
      result-is_error = abap_true.
      INSERT `Scan the bin and the product or the handling unit first` INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    " read again, not from the buffer: an earlier attempt may have counted
    DATA(lt_item) = candidates( it_item  = mo_reader->read_items( iv_warehouse = is_context-warehouse
                                                                  iv_bin       = lv_bin
                                                                  iv_refresh   = abap_true )
                                is_count = ls_count ).

    READ TABLE lt_item INTO DATA(ls_item) WITH KEY status = zcerp_if_ewm_mob_pi_backend=>c_status-active.
    IF sy-subrc <> 0.
      LOOP AT lt_item INTO ls_item WHERE status = zcerp_if_ewm_mob_pi_backend=>c_status-counted
                                      OR status = zcerp_if_ewm_mob_pi_backend=>c_status-posted.
        INSERT |Document { ls_item-doc_number } item { ls_item-item_no } is already counted - not counted again|
               INTO TABLE result-t_message.
        result-t_display = display( iv_bin   = lv_bin
                                    is_item  = ls_item
                                    is_count = ls_count ).
        RETURN.
      ENDLOOP.
      result-is_error = abap_true.
      INSERT `No open count for this bin` INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(ls_result) = mo_reader->enter_count( iv_warehouse = is_context-warehouse
                                              is_item      = ls_item
                                              is_count     = ls_count ).
    result-is_error  = ls_result-is_error.
    result-t_message = ls_result-t_message.
    IF result-is_error = abap_true.
      RETURN.
    ENDIF.
    INSERT |Counted: document { ls_item-doc_number } item { ls_item-item_no }| INTO TABLE result-t_message.
    result-t_display = display( iv_bin   = lv_bin
                                is_item  = ls_item
                                is_count = ls_count ).

  ENDMETHOD.

  METHOD collected.

    result = VALUE #( is_context-t_value[ object = iv_object ] OPTIONAL ).

  ENDMETHOD.

  METHOD candidates.

    " the item of what was counted ...
    LOOP AT it_item INTO DATA(ls_item).
      IF ( is_count-hu IS NOT INITIAL AND to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-hu ) ) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( is_count-hu ) ) )
          OR ( is_count-hu IS INITIAL AND ls_item-product IS NOT INITIAL
               AND to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-product ) ) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( is_count-product ) ) ).
        INSERT ls_item INTO TABLE result.
      ENDIF.
    ENDLOOP.
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    " ... else the item that counts the whole bin
    LOOP AT it_item INTO ls_item WHERE product IS INITIAL AND hu IS INITIAL.
      INSERT ls_item INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD display.

    DATA(lv_group) = |Document { is_item-doc_number } item { is_item-item_no }|.

    INSERT VALUE #( group      = lv_group
                    label      = `Bin`
                    value      = iv_bin
                    link_kind  = z2ui5_if_mob_types=>c_kind-bin
                    link_value = iv_bin ) INTO TABLE result.
    IF is_count-hu IS NOT INITIAL.
      INSERT VALUE #( group      = lv_group
                      label      = `Handling unit`
                      value      = is_count-hu
                      link_kind  = z2ui5_if_mob_types=>c_kind-hu
                      link_value = is_count-hu ) INTO TABLE result.
    ELSE.
      INSERT VALUE #( group      = lv_group
                      label      = `Product`
                      value      = is_count-product
                      link_kind  = z2ui5_if_mob_types=>c_kind-product
                      link_value = is_count-product ) INTO TABLE result.
      INSERT VALUE #( group = lv_group
                      label = `Quantity`
                      value = is_count-quantity
                      unit  = is_count-unit ) INTO TABLE result.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
