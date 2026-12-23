"! The order step of the consumption for a manufacturing order
"! (zcerp_cl_ewm_mob_gi, GI_PRODUCTION): takes a scanned or typed
"! manufacturing order only when the warehouse has a component of it that
"! is staged and still to be consumed. An order number is nothing the
"! lookup can confirm, so the scan arrives as kind ACCOUNT. Holds no state
"! of its own: the components are read through the process, once per
"! roundtrip. Never changes the context.
CLASS zcerp_cl_ewm_mob_gi_step_ord DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_step.

    "! @parameter iv_id      | id of the step, unique within the process
    "! @parameter io_process | the process, which reads the components
    METHODS constructor
      IMPORTING
        iv_id      TYPE string
        io_process TYPE REF TO zcerp_cl_ewm_mob_gi.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mv_id      TYPE string.
    DATA mo_process TYPE REF TO zcerp_cl_ewm_mob_gi.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_gi_step_ord IMPLEMENTATION.

  METHOD constructor.

    mv_id      = iv_id.
    mo_process = io_process.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = VALUE #( id          = mv_id
                      object      = z2ui5_if_mob_types=>c_object-account
                      instruction = `Scan or enter the manufacturing order`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-account ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    " DONE with the order number as the warehouse shows it; ERROR when the
    " warehouse has no component of it, or none is staged and still to be
    " consumed. Raises when the components cannot be read.

    DATA(lv_order) = condense( is_token-value ).
    IF lv_order IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    DATA(lt_component) = mo_process->components_get( iv_warehouse = is_context-warehouse
                                                     iv_order     = lv_order ).
    IF lt_component IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Order { lv_order } has no components in warehouse { is_context-warehouse }|.
      RETURN.
    ENDIF.

    LOOP AT lt_component TRANSPORTING NO FIELDS WHERE staged > 0 AND open > 0.
      EXIT.
    ENDLOOP.
    IF sy-subrc <> 0.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Order { lv_order } has nothing staged that is still to be consumed|.
      RETURN.
    ENDIF.

    result-status = z2ui5_if_mob_types=>c_step_status-done.
    result-value  = lt_component[ 1 ]-order.

  ENDMETHOD.

ENDCLASS.
