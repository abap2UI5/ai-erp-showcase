"! <p class="shorttext synchronized" lang="en">Mobile SDK apps PP - confirm a handling unit to its order</p>
"!
"! The worker scans a handling unit that was packed for a production
"! order and posts with F4: the quantity of the handling unit is confirmed
"! to the order as yield, and the handling unit is received into stock.
"!
"! One standard step (z2ui5_cl_mob_step_verify) with a check
"! (z2ui5_if_mob_check): the handling unit has to exist, to be the outer
"! one, to belong to an order that exists, and something has to be left to
"! post. What the scan field then says is what the worker posts: product,
"! quantity and order.
"!
"! The two postings are two calls of the system
"! (z2ui5_if_mob_pp_backend). When the goods receipt fails after the
"! confirmation was written, the posting reports an error and the worker
"! posts again: the handling unit says that it is confirmed, so only the
"! goods receipt is repeated.
CLASS z2ui5_cl_mob_pp_hu_confirm DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_check.

    CONSTANTS c_id TYPE string VALUE `PP_HU_CONFIRM`.

    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO z2ui5_if_mob_pp_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO z2ui5_if_mob_pp_backend.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.

    " why the handling unit cannot be posted - initial: it can
    METHODS obstacle
      IMPORTING
        iv_hu         TYPE string
        is_hu         TYPE z2ui5_if_mob_pp_backend=>ty_s_hu
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS z2ui5_cl_mob_pp_hu_confirm IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = `SOURCE_HU`
                                         iv_object      = z2ui5_if_mob_types=>c_object-source_hu
                                         it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                         iv_instruction = `Scan the handling unit of the production order`
                                         iv_label       = `Handling unit`
                                         io_proposal    = me
                                         io_check       = me ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      title             = `Confirm handling unit to order`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      area              = z2ui5_if_mob_pp_backend=>c_area
                      sort              = 30
                      s_default_profile = VALUE #(
                          t_object = VALUE #( ( object     = z2ui5_if_mob_types=>c_object-source_hu
                                                verify     = abap_true
                                                changeable = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " the worker picks the handling unit - there is no work to fetch
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    " nothing is proposed
    result-object = iv_object.

  ENDMETHOD.

  METHOD z2ui5_if_mob_check~check_value.

    DATA(lv_hu) = to_upper( condense( is_value-value ) ).
    DATA(ls_hu) = mo_backend->hu_read( lv_hu ).

    result-message = obstacle( iv_hu = lv_hu
                               is_hu = ls_hu ).
    IF result-message IS NOT INITIAL.
      result-refused = abap_true.
      RETURN.
    ENDIF.

    result-value   = ls_hu-hu.
    result-message = condense( |{ ls_hu-quantity } { ls_hu-unit } of { ls_hu-product } { ls_hu-product_text }| )
                  && | for order { ls_hu-order }|.
    IF ls_hu-confirmed = abap_true.
      result-message = |{ result-message } - already confirmed, the goods receipt is open|.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA(lv_hu) = to_upper( condense( VALUE #( is_context-t_value[ object = z2ui5_if_mob_types=>c_object-source_hu ]-value OPTIONAL ) ) ).
    IF lv_hu IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `No handling unit is scanned - nothing posted`.
    ENDIF.

    " read again: between the scan and the posting somebody else may have
    " posted
    DATA(ls_hu) = mo_backend->hu_read( lv_hu ).
    DATA(lv_obstacle) = obstacle( iv_hu = lv_hu
                                  is_hu = ls_hu ).
    IF lv_obstacle IS NOT INITIAL.
      result-is_error = abap_true.
      INSERT |{ lv_obstacle } - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(lv_group) = |Handling unit { ls_hu-hu }|.
    result-t_display = VALUE #( ( group = lv_group
                                  label = `Order`
                                  value = ls_hu-order )
                                ( group = lv_group
                                  label = condense( |{ ls_hu-product } { ls_hu-product_text }| )
                                  value = ls_hu-quantity
                                  unit  = ls_hu-unit ) ).

    " a confirmation that is written is not written again: the attempt
    " that broke off after it continues with the goods receipt
    IF ls_hu-confirmed = abap_false.
      DATA(lv_confirmation) = mo_backend->confirm( iv_hu      = ls_hu-hu
                                                   iv_attempt = is_context-attempt_id ).
      INSERT |Confirmation { lv_confirmation }: { ls_hu-quantity } { ls_hu-unit } to order { ls_hu-order }| INTO TABLE result-t_message.
      INSERT VALUE #( group = lv_group
                      label = `Confirmation`
                      value = lv_confirmation ) INTO TABLE result-t_display.
    ENDIF.

    TRY.
        DATA(lv_document) = mo_backend->goods_receipt( iv_hu      = ls_hu-hu
                                                       iv_attempt = is_context-attempt_id ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        " the confirmation stays - it is committed. The worker posts
        " again, and only the goods receipt is repeated
        result-is_error = abap_true.
        INSERT |Goods receipt of handling unit { ls_hu-hu } failed: { lx_error->get_text( ) }| INTO TABLE result-t_message.
        INSERT `The confirmation is posted - post again for the goods receipt only` INTO TABLE result-t_message.
        RETURN.
    ENDTRY.

    INSERT |Goods receipt { lv_document }: handling unit { ls_hu-hu } is in stock| INTO TABLE result-t_message.
    INSERT VALUE #( group = lv_group
                    label = `Goods receipt`
                    value = lv_document ) INTO TABLE result-t_display.

  ENDMETHOD.

  METHOD obstacle.

    IF is_hu-hu IS INITIAL.
      result = |Handling unit { iv_hu } is not known|.
    ELSEIF is_hu-top_level = abap_false.
      result = |Handling unit { is_hu-hu } is packed into another one - scan the outer handling unit|.
    ELSEIF is_hu-order IS INITIAL.
      result = |Handling unit { is_hu-hu } does not belong to a production order|.
    ELSEIF is_hu-confirmed = abap_true AND is_hu-received = abap_true.
      result = |Handling unit { is_hu-hu } is already confirmed and received|.
    ELSEIF mo_backend->order_exists( is_hu-order ) = abap_false.
      result = |Production order { is_hu-order } of handling unit { is_hu-hu } cannot be confirmed|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
