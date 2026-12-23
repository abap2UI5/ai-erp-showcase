"! The product step of the process "Repack": takes a scanned product only
"! when it is in the source handling unit of the work - something
"! z2ui5_cl_mob_step_verify cannot express, as it compares with one proposed
"! value. Holds no state of its own: the source handling unit comes from
"! the context, its contents from zcerp_cl_ewm_mob_rp_stock (read once per
"! roundtrip). Never changes the context.
CLASS zcerp_cl_ewm_mob_rp_step_prod DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_step.

    "! @parameter iv_id    | id of the step, unique within the process
    "! @parameter io_stock | the contents of the handling units
    METHODS constructor
      IMPORTING
        iv_id    TYPE string
        io_stock TYPE REF TO zcerp_cl_ewm_mob_rp_stock.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mv_id    TYPE string.
    DATA mo_stock TYPE REF TO zcerp_cl_ewm_mob_rp_stock.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_rp_step_prod IMPLEMENTATION.

  METHOD constructor.

    mv_id    = iv_id.
    mo_stock = io_stock.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    " no backend call: the flow asks on every scan
    result = VALUE #( id          = mv_id
                      object      = z2ui5_if_mob_types=>c_object-product
                      instruction = `Scan the product to repack`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    " DONE with the product number as the handling unit holds it when the
    " product is in exactly one stock item of the source handling unit;
    " ERROR when the source handling unit is not scanned yet, the product
    " is not in it, or it is there in several stock items (batches, stock
    " types - this process has no step to tell them apart). Raises when
    " the source handling unit cannot be read.

    DATA(lv_product) = condense( is_token-value ).
    IF lv_product IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    DATA(lv_hu) = VALUE string( is_context-t_value[ object = z2ui5_if_mob_types=>c_object-source_hu ]-value OPTIONAL ).
    IF lv_hu IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Scan the source handling unit first`.
      RETURN.
    ENDIF.

    DATA(lt_item) = mo_stock->find_product( iv_warehouse = is_context-warehouse
                                            iv_hu        = lv_hu
                                            iv_product   = lv_product ).
    CASE lines( lt_item ).
      WHEN 0.
        result-status  = z2ui5_if_mob_types=>c_step_status-error.
        result-message = |Product { lv_product } is not in handling unit { lv_hu }|.
      WHEN 1.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = lt_item[ 1 ]-product.
      WHEN OTHERS.
        result-status  = z2ui5_if_mob_types=>c_step_status-error.
        result-message = |Product { lv_product } is in handling unit { lv_hu } in { lines( lt_item ) } stock items | &&
                         |(batches or stock types) - this process cannot tell them apart|.
    ENDCASE.

  ENDMETHOD.

ENDCLASS.
