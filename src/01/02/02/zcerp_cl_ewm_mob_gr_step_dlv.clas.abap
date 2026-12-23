"! The delivery step of the process "Goods receipt": takes a scanned
"! inbound delivery only when the warehouse has it and it still has an
"! item with an open quantity. A delivery number is no storage bin,
"! handling unit or product, so the scan arrives as kind UNKNOWN. Holds no
"! state of its own: the delivery is read through the process, once per
"! roundtrip. Never changes the context.
CLASS zcerp_cl_ewm_mob_gr_step_dlv DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_step.

    "! @parameter iv_id      | id of the step, unique within the process
    "! @parameter io_process | the process, which reads the delivery
    METHODS constructor
      IMPORTING
        iv_id      TYPE string
        io_process TYPE REF TO zcerp_cl_ewm_mob_gr.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mv_id      TYPE string.
    DATA mo_process TYPE REF TO zcerp_cl_ewm_mob_gr.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_gr_step_dlv IMPLEMENTATION.

  METHOD constructor.

    mv_id      = iv_id.
    mo_process = io_process.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = VALUE #( id          = mv_id
                      object      = zcerp_cl_ewm_mob_gr=>c_object_delivery
                      instruction = `Scan the inbound delivery`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    " DONE with the delivery number as the warehouse shows it; ERROR when
    " the warehouse has no such delivery or it is received completely.
    " Raises when it cannot be read.

    DATA ls_delivery TYPE zcerp_if_ewm_mob_gr_backend=>ty_s_delivery.
    DATA lt_item     TYPE zcerp_if_ewm_mob_gr_backend=>ty_t_item.

    DATA(lv_delivery) = condense( is_token-value ).
    IF lv_delivery IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    mo_process->delivery_get( EXPORTING iv_warehouse = is_context-warehouse
                                        iv_delivery  = lv_delivery
                              IMPORTING es_delivery  = ls_delivery
                                        et_item      = lt_item ).
    IF ls_delivery IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |{ lv_delivery } is no inbound delivery of warehouse { is_context-warehouse }|.
      RETURN.
    ENDIF.

    DATA(lv_open) = abap_false.
    LOOP AT lt_item INTO DATA(ls_item).
      IF ls_item-received < ls_item-quantity.
        lv_open = abap_true.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF lv_open = abap_false.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Inbound delivery { ls_delivery-delivery } is received completely|.
      RETURN.
    ENDIF.

    result-status = z2ui5_if_mob_types=>c_step_status-done.
    result-value  = ls_delivery-delivery.

  ENDMETHOD.

ENDCLASS.
