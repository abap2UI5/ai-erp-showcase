"! <p class="shorttext synchronized" lang="en">Load shipment - a step of the scanner process</p>
"!
"! The two steps of "Load shipment" (zcerp_cl_sd_mob_load):
"! <ul>
"! <li>SHIPMENT takes the shipment number. Refused: a shipment that does
"! not exist, has no delivery or is loaded already (loading end set).</li>
"! <li>LOADED takes one handling unit or delivery of the shipment after
"! the other. A delivery number loads the delivery with all its handling
"! units. The step stays until everything is loaded; the value of its
"! object is the list of what is loaded so far, separated by commas. Its
"! instruction says how much is loaded and what is still open.
"! Refused: what does not belong to the shipment, and what is loaded
"! already.</li>
"! </ul>
"! The shipment is read anew for every question - the steps keep nothing
"! but their id and the backend.
CLASS zcerp_cl_sd_mob_load_step DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_step.

    CONSTANTS:
      BEGIN OF c_id,
        shipment TYPE string VALUE `SHIPMENT`,
        loaded   TYPE string VALUE `LOADED`,
      END OF c_id.

    CONSTANTS:
      "! The objects of the steps - their values in the context
      BEGIN OF c_object,
        shipment TYPE string VALUE `SHIPMENT`,
        loaded   TYPE string VALUE `LOADED`,
      END OF c_object.

    "! The stage from which a shipment counts as loaded: loading end
    CONSTANTS c_loaded_stage TYPE i VALUE 4.

    "! @parameter iv_id      | c_id-shipment or c_id-loaded
    "! @parameter io_backend | the shipments
    METHODS constructor
      IMPORTING
        iv_id      TYPE string
        io_backend TYPE REF TO zcerp_if_sd_mob_load_backend.

    "! The units loaded so far, as the value of the object LOADED holds them
    CLASS-METHODS loaded_of
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE string_table.

    "! The units of a shipment a scanned value stands for: the handling unit,
    "! or every unit of the delivery
    CLASS-METHODS units_of_value
      IMPORTING
        it_unit       TYPE zcerp_if_sd_mob_load_backend=>ty_t_unit
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA mv_id      TYPE string.
    DATA mo_backend TYPE REF TO zcerp_if_sd_mob_load_backend.

    METHODS shipment_take
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result.

    METHODS unit_take
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result.

    "! The shipment of the context, read
    METHODS shipment_read
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_mob_load_backend=>ty_s_shipment.

ENDCLASS.


CLASS zcerp_cl_sd_mob_load_step IMPLEMENTATION.

  METHOD constructor.

    mv_id      = iv_id.
    mo_backend = io_backend.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    IF mv_id = c_id-shipment.
      result = VALUE #( id          = c_id-shipment
                        object      = c_object-shipment
                        instruction = `Scan the shipment`
                        t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) ) ).
      RETURN.
    ENDIF.

    result = VALUE #( id          = c_id-loaded
                      object      = c_object-loaded
                      instruction = `Scan a handling unit or a delivery of the shipment`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu )
                                             ( z2ui5_if_mob_types=>c_kind-unknown ) ) ).

    " what is loaded and what is still open
    DATA(ls_shipment) = shipment_read( is_context ).
    IF ls_shipment-t_unit IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_loaded) = loaded_of( is_context ).
    DATA(lt_open) = VALUE string_table( ).
    LOOP AT ls_shipment-t_unit INTO DATA(ls_unit).
      IF NOT line_exists( lt_loaded[ table_line = ls_unit-unit ] ).
        INSERT ls_unit-unit INTO TABLE lt_open.
      ENDIF.
    ENDLOOP.
    result-instruction = |Shipment { ls_shipment-shipment }: { lines( ls_shipment-t_unit ) - lines( lt_open ) } of | &&
                         |{ lines( ls_shipment-t_unit ) } loaded. Scan the next one - open: | &&
                         concat_lines_of( table = lt_open
                                          sep   = `, ` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    IF mv_id = c_id-shipment.
      result = shipment_take( is_token ).
    ELSE.
      result = unit_take( is_token   = is_token
                          is_context = is_context ).
    ENDIF.

  ENDMETHOD.

  METHOD shipment_take.

    mo_backend->read_shipment( EXPORTING iv_shipment = is_token-value
                               IMPORTING es_shipment = DATA(ls_shipment)
                                         ev_is_error = DATA(lv_error)
                                         et_message  = DATA(lt_message) ).
    IF lv_error = abap_true.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = concat_lines_of( table = lt_message
                                                   sep   = ` ` ) ).
      RETURN.
    ENDIF.
    IF ls_shipment-stage >= c_loaded_stage.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |Shipment { ls_shipment-shipment } is loaded already| ).
      RETURN.
    ENDIF.
    IF ls_shipment-t_unit IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |Shipment { ls_shipment-shipment } has no delivery - nothing to load| ).
      RETURN.
    ENDIF.

    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = ls_shipment-shipment ).

  ENDMETHOD.

  METHOD unit_take.

    DATA(ls_shipment) = shipment_read( is_context ).
    DATA(lt_unit) = units_of_value( it_unit  = ls_shipment-t_unit
                                    iv_value = is_token-value ).
    IF lt_unit IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |{ is_token-value } does not belong to shipment { ls_shipment-shipment }| ).
      RETURN.
    ENDIF.

    DATA(lt_loaded) = loaded_of( is_context ).
    DATA(lv_new) = 0.
    LOOP AT lt_unit INTO DATA(lv_unit).
      IF NOT line_exists( lt_loaded[ table_line = lv_unit ] ).
        INSERT lv_unit INTO TABLE lt_loaded.
        lv_new = lv_new + 1.
      ENDIF.
    ENDLOOP.
    IF lv_new = 0.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |{ is_token-value } is loaded already| ).
      RETURN.
    ENDIF.

    result-value  = concat_lines_of( table = lt_loaded
                                     sep   = `,` ).
    result-status = COND #( WHEN lines( lt_loaded ) >= lines( ls_shipment-t_unit )
                            THEN z2ui5_if_mob_types=>c_step_status-done
                            ELSE z2ui5_if_mob_types=>c_step_status-stay ).
    IF result-status = z2ui5_if_mob_types=>c_step_status-stay.
      result-message = |{ is_token-value } loaded - { lines( lt_loaded ) } of { lines( ls_shipment-t_unit ) }|.
    ENDIF.

  ENDMETHOD.

  METHOD shipment_read.

    DATA(lv_shipment) = VALUE #( is_context-t_value[ object = c_object-shipment ]-value OPTIONAL ).
    IF lv_shipment IS INITIAL.
      RETURN.
    ENDIF.
    mo_backend->read_shipment( EXPORTING iv_shipment = lv_shipment
                               IMPORTING es_shipment = result ).

  ENDMETHOD.

  METHOD loaded_of.

    DATA(lv_loaded) = VALUE #( is_context-t_value[ object = c_object-loaded ]-value OPTIONAL ).
    IF lv_loaded IS NOT INITIAL.
      SPLIT lv_loaded AT `,` INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD units_of_value.

    DATA(lv_value) = zabaputil_cl_util_util_context=>conv_alpha_out( condense( iv_value ) ).
    IF lv_value IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT it_unit INTO DATA(ls_unit) WHERE unit = lv_value.
      INSERT ls_unit-unit INTO TABLE result.
    ENDLOOP.
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.
    " a delivery: all it holds
    LOOP AT it_unit INTO ls_unit WHERE delivery = lv_value.
      INSERT ls_unit-unit INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
