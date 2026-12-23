"! The bin step of the process "Physical inventory count": captures the
"! storage bin to count (object SOURCE_BIN) and takes it only when an
"! active physical inventory item counts it. Reads through the reader of
"! the process, never changes the context and holds nothing but the reader.
CLASS zcerp_cl_ewm_mob_pi_step_bin DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_step.

    "! the id of the step
    CONSTANTS c_id TYPE string VALUE `BIN`.

    "! @parameter io_reader | the reads of the process for this roundtrip
    METHODS constructor
      IMPORTING
        io_reader TYPE REF TO zcerp_cl_ewm_mob_pi_reader.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_reader TYPE REF TO zcerp_cl_ewm_mob_pi_reader.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_pi_step_bin IMPLEMENTATION.

  METHOD constructor.

    mo_reader = io_reader.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = VALUE #( id          = c_id
                      object      = z2ui5_if_mob_types=>c_object-source_bin
                      instruction = `Scan the bin to count`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    DATA(lv_bin) = to_upper( condense( is_token-value ) ).
    IF lv_bin IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `Nothing was scanned` ).
      RETURN.
    ENDIF.

    DATA(lt_item) = mo_reader->read_items( iv_warehouse = is_context-warehouse
                                           iv_bin       = lv_bin ).
    IF NOT line_exists( lt_item[ status = zcerp_if_ewm_mob_pi_backend=>c_status-active ] ).
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `No open count for this bin` ).
      RETURN.
    ENDIF.

    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = lv_bin ).

  ENDMETHOD.

ENDCLASS.
