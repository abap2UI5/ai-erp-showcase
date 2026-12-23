"! Process "Count bin" in two kinds (build plan EWM-12), both reported as a
"! physical inventory count of the bin:
"! <ul>
"! <li>PI_ZERO "Zero stock check": the worker who took the last piece
"! scans the bin and confirms it is empty (Y) - or enters the quantity left
"! on it, and the product when the bin holds more than one</li>
"! <li>PI_LOW "Low stock check": the worker scans the bin and the product
"! (when the bin holds more than one) and counts what is left, 0 for
"! empty</li>
"! </ul>
"! The count goes into an active physical inventory item of the bin (and
"! product) when there is one; else a document is created for it with the
"! procedure set up as value PI_PROCEDURE of the process
"! (z2ui5_if_mob_settings) - not set up: HL, the ad-hoc count of a bin.
"! Nothing is proposed: the count is blind, the book quantity is shown
"! after the posting.
"!
"! Protection against a repeated posting: a bin (and product) with a
"! counted, not yet posted item is not counted again - EWM itself creates
"! no second document for it. The backend is reached through
"! zcerp_if_ewm_mob_low_backend only. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_ewm_mob_low DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step_logic.

    CONSTANTS:
      "! the two kinds of the process
      BEGIN OF c_id,
        zero TYPE string VALUE `PI_ZERO`,
        low  TYPE string VALUE `PI_LOW`,
      END OF c_id.

    CONSTANTS:
      BEGIN OF c_step,
        bin     TYPE string VALUE `BIN`,
        product TYPE string VALUE `PRODUCT`,
        count   TYPE string VALUE `COUNT`,
      END OF c_step.

    "! the setting with the physical inventory procedure of a new document
    CONSTANTS c_parameter_procedure TYPE string VALUE `PI_PROCEDURE`.
    "! the procedure when none is set up: ad-hoc physical inventory of a bin
    CONSTANTS c_default_procedure TYPE string VALUE `HL`.

    "! @parameter iv_id       | a value of c_id
    "! @parameter io_backend  | the warehouse - not supplied:
    "!                          zcerp_cl_ewm_mob_low_backend (business-api)
    "! @parameter io_settings | where the procedure is set up - not
    "!                          supplied: zcerp_cl_ewm_mob_settings
    METHODS constructor
      IMPORTING
        iv_id       TYPE string
        io_backend  TYPE REF TO zcerp_if_ewm_mob_low_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_buffer,
        warehouse TYPE string,
        bin       TYPE string,
        t_stock   TYPE zcerp_if_ewm_mob_low_backend=>ty_t_stock,
      END OF ty_s_buffer.
    TYPES ty_t_buffer TYPE STANDARD TABLE OF ty_s_buffer WITH EMPTY KEY.

    DATA mv_id       TYPE string.
    DATA mo_backend  TYPE REF TO zcerp_if_ewm_mob_low_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA mt_buffer   TYPE ty_t_buffer.

    " the book stock of a bin, read once per roundtrip
    METHODS stock
      IMPORTING
        iv_warehouse  TYPE string
        iv_bin        TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_low_backend=>ty_t_stock
      RAISING
        z2ui5_cx_mob_error.

    " the products on the bin of the context
    METHODS products
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE string_table
      RAISING
        z2ui5_cx_mob_error.

    " the count of the context as a number; initial when none was given
    METHODS counted
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      EXPORTING
        ev_given      TYPE abap_bool
        ev_quantity   TYPE zcerp_if_ewm_mob_low_backend=>ty_quantity.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    METHODS same
      IMPORTING
        iv_a          TYPE string
        iv_b          TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS quantity_text
      IMPORTING
        iv_quantity   TYPE zcerp_if_ewm_mob_low_backend=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_low IMPLEMENTATION.

  METHOD constructor.

    mv_id = iv_id.
    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_low_backend( ).
    ENDIF.
    mo_settings = io_settings.
    IF mo_settings IS NOT BOUND.
      mo_settings = NEW zcerp_cl_ewm_mob_settings( ).
    ENDIF.

    DATA(lo_bin) = NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-bin
                                                    iv_object      = z2ui5_if_mob_types=>c_object-source_bin
                                                    it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                                    iv_instruction = `Scan the bin to count`
                                                    iv_label       = `Bin`
                                                    io_proposal    = me ).
    DATA(lo_product) = NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-product
                                                    iv_object      = z2ui5_if_mob_types=>c_object-product
                                                    it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                                    iv_instruction = `Scan the product you count`
                                                    io_logic       = me ).
    DATA(lo_count) = NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-count
                                                  iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                                  it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity )
                                                                            ( z2ui5_if_mob_types=>c_kind-unknown ) )
                                                  iv_instruction = `Count the quantity left on the bin - 0 when it is empty`
                                                  io_logic       = me ).
    " zero stock: is it empty? - the product only when something is left
    IF mv_id = c_id-zero.
      mt_step = VALUE #( ( lo_bin ) ( lo_count ) ( lo_product ) ).
    ELSE.
      mt_step = VALUE #( ( lo_bin ) ( lo_product ) ( lo_count ) ).
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = mv_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = COND #( WHEN mv_id = c_id-zero THEN `Zero stock check` ELSE `Low stock check` )
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = COND #( WHEN mv_id = c_id-zero THEN 52 ELSE 53 )
                      s_default_profile = VALUE #(
                          t_object = VALUE #( verify     = abap_true
                                              changeable = abap_true
                                              ( object = z2ui5_if_mob_types=>c_object-source_bin )
                                              ( object = z2ui5_if_mob_types=>c_object-product )
                                              ( object = z2ui5_if_mob_types=>c_object-quantity ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    " the bin is captured, nothing else is proposed
    result-object = iv_object.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_instruction.

    IF iv_step = c_step-count AND mv_id = c_id-zero.
      result = `Is the bin empty? Y = empty - else enter the quantity left`.
    ELSEIF iv_step = c_step-count.
      DATA(lv_product) = value_get( is_context = is_context
                                    iv_object  = z2ui5_if_mob_types=>c_object-product )-value.
      IF lv_product IS INITIAL.
        DATA(lt_product) = products( is_context ).
        IF lines( lt_product ) = 1.
          lv_product = lt_product[ 1 ].
        ENDIF.
      ENDIF.
      IF lv_product IS NOT INITIAL.
        result = |Count { lv_product } left on the bin - 0 when it is empty|.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_is_needed.

    IF iv_step <> c_step-product.
      result = abap_true.
      RETURN.
    ENDIF.
    IF value_get( is_context = is_context
                  iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value IS INITIAL.
      result = abap_true.
      RETURN.
    ENDIF.
    " one product on the bin: that one is counted
    IF lines( products( is_context ) ) = 1.
      result = abap_false.
      RETURN.
    ENDIF.
    IF mv_id = c_id-low.
      result = abap_true.
      RETURN.
    ENDIF.
    " zero stock: only when something is left
    counted( EXPORTING is_context  = is_context
             IMPORTING ev_given    = DATA(lv_given)
                       ev_quantity = DATA(lv_quantity) ).
    result = xsdbool( lv_given = abap_true AND lv_quantity > 0 ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_on_token.

    DATA lv_quantity TYPE zcerp_if_ewm_mob_low_backend=>ty_quantity.

    DATA(lv_value) = to_upper( condense( is_token-value ) ).
    result-status = z2ui5_if_mob_types=>c_step_status-error.
    IF lv_value IS INITIAL.
      result-message = `Nothing was entered`.
      RETURN.
    ENDIF.

    CASE iv_step.

      WHEN c_step-product.
        DATA(lv_bin) = value_get( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
        DATA(lt_product) = products( is_context ).
        IF lt_product IS NOT INITIAL AND NOT line_exists( lt_product[ table_line = lv_value ] ).
          result-message = |Product { lv_value } is not booked on bin { lv_bin } - | &&
                           |count it with "Physical inventory count" and report it to the supervisor|.
          RETURN.
        ENDIF.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = lv_value.

      WHEN c_step-count.
        IF mv_id = c_id-zero AND ( lv_value = `Y` OR lv_value = `YES` ).
          result-status = z2ui5_if_mob_types=>c_step_status-done.
          result-value  = `0`.
          RETURN.
        ENDIF.
        TRY.
            lv_quantity = lv_value.
          CATCH cx_sy_conversion_error.
            result-message = COND #( WHEN mv_id = c_id-zero
                                     THEN |{ lv_value } is no answer - Y when the bin is empty, else the quantity left|
                                     ELSE |{ lv_value } is not a quantity| ).
            RETURN.
        ENDTRY.
        IF lv_quantity < 0.
          result-message = `A count is never negative`.
          RETURN.
        ENDIF.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = quantity_text( lv_quantity ).
        result-unit   = to_upper( is_token-unit ).

      WHEN OTHERS.
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text = |Step { iv_step } is not a step of process { mv_id }|.

    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA(lv_bin) = condense( value_get( is_context = is_context
                                        iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value ).
    counted( EXPORTING is_context  = is_context
             IMPORTING ev_given    = DATA(lv_given)
                       ev_quantity = DATA(lv_quantity) ).
    IF lv_bin IS INITIAL OR lv_given = abap_false.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Bin or count missing - nothing posted`.
    ENDIF.

    " the product: scanned, else the only one on the bin; none for an
    " empty bin with several products - the whole bin is counted then
    DATA(lt_stock) = mo_backend->read_stock( iv_warehouse = is_context-warehouse
                                             iv_bin       = lv_bin ).
    DATA(lv_product) = to_upper( condense( value_get( is_context = is_context
                                                      iv_object  = z2ui5_if_mob_types=>c_object-product )-value ) ).
    DATA(lt_product) = VALUE string_table( FOR GROUPS lv_group OF ls_group IN lt_stock GROUP BY ls_group-product ( lv_group ) ).
    IF lv_product IS INITIAL AND lines( lt_product ) = 1.
      lv_product = lt_product[ 1 ].
    ENDIF.
    IF lv_product IS INITIAL AND lv_quantity > 0.
      result-is_error = abap_true.
      INSERT `Scan the product you counted - nothing posted` INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    " an item of the bin (and product): counted already - nothing; active - count it
    DATA(lt_item) = mo_backend->read_items( iv_warehouse = is_context-warehouse
                                            iv_bin       = lv_bin ).
    DATA ls_active TYPE zcerp_if_ewm_mob_pi_backend=>ty_s_item.
    LOOP AT lt_item INTO DATA(ls_item) WHERE hu IS INITIAL.
      IF ls_item-product IS NOT INITIAL AND same( iv_a = ls_item-product
                                                  iv_b = lv_product ) = abap_false.
        CONTINUE.
      ENDIF.
      IF ls_item-status = zcerp_if_ewm_mob_pi_backend=>c_status-counted.
        INSERT |Bin { lv_bin } is counted in physical inventory document { ls_item-doc_number } already | &&
               |and waits for its posting - nothing posted| INTO TABLE result-t_message.
        result-t_display = VALUE #( group = |Bin { lv_bin }|
                                    ( label = `Counted in`  value = ls_item-doc_number ) ).
        RETURN.
      ENDIF.
      IF ls_item-status = zcerp_if_ewm_mob_pi_backend=>c_status-active AND ls_active IS INITIAL.
        ls_active = ls_item.
      ENDIF.
    ENDLOOP.

    DATA(lv_unit) = to_upper( condense( value_get( is_context = is_context
                                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity )-unit ) ).
    DATA(lv_book) = VALUE zcerp_if_ewm_mob_low_backend=>ty_quantity( ).
    DATA(lv_book_unit) = ``.
    LOOP AT lt_stock INTO DATA(ls_stock) WHERE product = lv_product.
      lv_book      = lv_book + ls_stock-quantity.
      lv_book_unit = ls_stock-unit.
    ENDLOOP.
    IF lv_unit IS INITIAL.
      lv_unit = lv_book_unit.
    ENDIF.

    DATA(lv_procedure) = mo_settings->get_parameter( iv_warehouse = is_context-warehouse
                                                     iv_process   = mv_id
                                                     iv_name      = c_parameter_procedure ).
    IF lv_procedure IS INITIAL.
      lv_procedure = c_default_procedure.
    ENDIF.

    DATA(ls_count) = mo_backend->count( iv_warehouse = is_context-warehouse
                                        is_count     = VALUE #( bin       = lv_bin
                                                                product   = lv_product
                                                                zero      = xsdbool( lv_quantity = 0 )
                                                                quantity  = lv_quantity
                                                                unit      = lv_unit
                                                                procedure = lv_procedure
                                                                s_item    = ls_active ) ).
    result-is_error  = ls_count-is_error.
    result-t_message = ls_count-t_message.
    IF ls_count-is_error = abap_true.
      RETURN.
    ENDIF.

    INSERT COND string( WHEN lv_quantity = 0
                        THEN |Bin { lv_bin } reported empty (physical inventory document { ls_count-document })|
                        ELSE |{ quantity_text( lv_quantity ) } { lv_unit } of { lv_product } counted on bin { lv_bin } | &&
                             |(physical inventory document { ls_count-document })| ) INTO TABLE result-t_message.
    result-t_display = VALUE #( group = |Bin { lv_bin }|
                                ( label = `Product`  value = COND #( WHEN lv_product IS INITIAL THEN `whole bin` ELSE lv_product ) )
                                ( label = `Book`     value = quantity_text( lv_book )     unit = lv_book_unit )
                                ( label = `Counted`  value = quantity_text( lv_quantity ) unit = lv_unit )
                                ( label = `Document` value = ls_count-document ) ).

  ENDMETHOD.

  METHOD stock.

    DATA(lv_bin) = to_upper( condense( iv_bin ) ).
    READ TABLE mt_buffer INTO DATA(ls_buffer) WITH KEY warehouse = iv_warehouse bin = lv_bin.
    IF sy-subrc <> 0.
      ls_buffer = VALUE #( warehouse = iv_warehouse
                           bin       = lv_bin
                           t_stock   = mo_backend->read_stock( iv_warehouse = iv_warehouse
                                                               iv_bin       = iv_bin ) ).
      INSERT ls_buffer INTO TABLE mt_buffer.
    ENDIF.
    result = ls_buffer-t_stock.

  ENDMETHOD.

  METHOD products.

    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    IF lv_bin IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT stock( iv_warehouse = is_context-warehouse
                   iv_bin       = lv_bin ) INTO DATA(ls_stock).
      IF NOT line_exists( result[ table_line = ls_stock-product ] ).
        INSERT ls_stock-product INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD counted.

    CLEAR: ev_given, ev_quantity.
    DATA(lv_value) = condense( value_get( is_context = is_context
                                          iv_object  = z2ui5_if_mob_types=>c_object-quantity )-value ).
    IF lv_value IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        ev_quantity = lv_value.
        ev_given    = abap_true.
      CATCH cx_sy_conversion_error.
        CLEAR ev_quantity.
    ENDTRY.

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO result WITH KEY object = iv_object.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD same.

    result = xsdbool( to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_a ) ) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_b ) ) ).

  ENDMETHOD.

  METHOD quantity_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = iv_quantity
                                                                          sep_decimal = '.' ).

  ENDMETHOD.

ENDCLASS.
