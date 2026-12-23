"! Process "Stock display" (id WM_STOCK_INFO, kind INFO): the worker scans a
"! bin, a material or a storage unit of the LE-WM warehouse and sees the
"! quants that are there.
"! <ul>
"! <li>a bin: its quants, material by material, with storage unit, batch
"! and stock category - in every storage type the bin exists in</li>
"! <li>a material: the bins and storage units that hold it, and the total
"! per stock category</li>
"! <li>a storage unit: the bin it is on and its content</li>
"! </ul>
"! A group shows at most c_max_lines lines - they are for a phone screen -
"! and a last line says how many there were. Every line that names a bin,
"! a storage unit or a material can be tapped and asks for it.
"!
"! The process is its one step (z2ui5_if_mob_step): the step collects
"! no object, so the scan is read at once and the answer kept in the
"! instance; post( ) of the same roundtrip shows it. Create the instance
"! per roundtrip. Nothing of it has run on an ERP system.
CLASS zcerp_cl_wm_mob_si DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_step.

    "! the id of the process
    CONSTANTS c_id TYPE string VALUE `WM_STOCK_INFO`.
    "! the id of its step
    CONSTANTS c_step TYPE string VALUE `QUERY`.
    "! at most this many lines of one group are shown for one query
    CONSTANTS c_max_lines TYPE i VALUE 200.

    "! @parameter io_backend | the warehouse - not supplied: LE-WM through
    "!                         business-api (zcerp_cl_wm_mob_si_backend)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_wm_mob_si_backend OPTIONAL.

    "! The stock category as the worker reads it.
    "! @parameter iv_category | BESTQ: initial, Q, S or R
    CLASS-METHODS category_text
      IMPORTING
        iv_category   TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_answer,
        warehouse TYPE string,
        kind      TYPE string,
        value     TYPE string,
        t_display TYPE z2ui5_if_mob_types=>ty_t_display,
      END OF ty_s_answer.

    DATA mo_backend TYPE REF TO zcerp_if_wm_mob_si_backend.
    DATA ms_answer  TYPE ty_s_answer.

    METHODS answer_bin
      IMPORTING
        iv_warehouse TYPE string
        iv_bin       TYPE string
      EXPORTING
        ev_found     TYPE abap_bool
        et_display   TYPE z2ui5_if_mob_types=>ty_t_display
      RAISING
        z2ui5_cx_mob_error.

    METHODS answer_material
      IMPORTING
        iv_warehouse TYPE string
        iv_material  TYPE string
      EXPORTING
        ev_found     TYPE abap_bool
        et_display   TYPE z2ui5_if_mob_types=>ty_t_display
      RAISING
        z2ui5_cx_mob_error.

    METHODS answer_su
      IMPORTING
        iv_warehouse TYPE string
        iv_su        TYPE string
      EXPORTING
        ev_found     TYPE abap_bool
        et_display   TYPE z2ui5_if_mob_types=>ty_t_display.

    " the line of a quant on a bin or in a storage unit: the material
    METHODS material_line
      IMPORTING
        iv_group      TYPE string
        is_quant      TYPE zcerp_if_wm_mob_si_backend=>ty_s_quant
        iv_with_su    TYPE abap_bool
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_display.

    " batch, stock category and what is not available, for a label
    METHODS details
      IMPORTING
        is_quant      TYPE zcerp_if_wm_mob_si_backend=>ty_s_quant
      RETURNING
        VALUE(result) TYPE string.

    METHODS cap
      IMPORTING
        iv_group   TYPE string
      CHANGING
        ct_display TYPE z2ui5_if_mob_types=>ty_t_display.

    METHODS quantity_text
      IMPORTING
        iv_quantity   TYPE zcerp_if_wm_mob_si_backend=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

    METHODS raise_error
      IMPORTING
        it_message TYPE string_table
        iv_default TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_wm_mob_si IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_wm_mob_si_backend( ).
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id             = c_id
                      area           = zcerp_cl_99_mob_hosts=>cs_module-wm
                      title          = `Stock display`
                      kind           = z2ui5_if_mob_types=>c_process_kind-info
                      needs_resource = abap_false
                      sort           = 80 ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = VALUE #( ( me ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " a query needs no work: the worker scans what they want to know about
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    IF ms_answer-value IS INITIAL OR ms_answer-warehouse <> to_upper( condense( is_context-warehouse ) ).
      result-is_error = abap_true.
      INSERT `Scan bin, material or storage unit` INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    result-t_display = ms_answer-t_display.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = VALUE #( id          = c_step
                      instruction = `Scan bin, material or storage unit`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin )
                                             ( z2ui5_if_mob_types=>c_kind-hu )
                                             ( z2ui5_if_mob_types=>c_kind-product ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    DATA ls_answer TYPE ty_s_answer.
    DATA lv_found  TYPE abap_bool.

    ls_answer = VALUE #( warehouse = to_upper( condense( is_context-warehouse ) )
                         kind      = is_token-kind
                         value     = to_upper( condense( is_token-value ) ) ).
    IF ls_answer-value IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    CASE ls_answer-kind.
      WHEN z2ui5_if_mob_types=>c_kind-bin.
        answer_bin( EXPORTING iv_warehouse = ls_answer-warehouse
                              iv_bin       = ls_answer-value
                    IMPORTING ev_found     = lv_found
                              et_display   = ls_answer-t_display ).
        result-message = |Bin { ls_answer-value } is not known|.
      WHEN z2ui5_if_mob_types=>c_kind-hu.
        answer_su( EXPORTING iv_warehouse = ls_answer-warehouse
                             iv_su        = ls_answer-value
                   IMPORTING ev_found     = lv_found
                             et_display   = ls_answer-t_display ).
        result-message = |Storage unit { ls_answer-value } is not known|.
      WHEN z2ui5_if_mob_types=>c_kind-product.
        answer_material( EXPORTING iv_warehouse = ls_answer-warehouse
                                   iv_material  = ls_answer-value
                         IMPORTING ev_found     = lv_found
                                   et_display   = ls_answer-t_display ).
        result-message = |Material { ls_answer-value } is not known|.
      WHEN OTHERS.
        result-message = |{ ls_answer-value } is no bin, no material and no storage unit|.
    ENDCASE.

    IF lv_found = abap_false.
      " the query stays what it was
      result-status = z2ui5_if_mob_types=>c_step_status-error.
      RETURN.
    ENDIF.

    ms_answer = ls_answer.
    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done ).

  ENDMETHOD.

  METHOD answer_bin.

    DATA lt_type    TYPE string_table.
    DATA lt_quant   TYPE zcerp_if_wm_mob_si_backend=>ty_t_quant.
    DATA lv_error   TYPE abap_bool.
    DATA lt_message TYPE string_table.

    CLEAR: ev_found, et_display.

    mo_backend->read_bin_types( EXPORTING iv_warehouse = iv_warehouse
                                          iv_bin       = iv_bin
                                IMPORTING et_type      = lt_type
                                          ev_is_error  = lv_error
                                          et_message   = lt_message ).
    IF lv_error = abap_true.
      raise_error( it_message = lt_message
                   iv_default = |Bin { iv_bin } could not be read| ).
    ENDIF.
    IF lt_type IS INITIAL.
      RETURN.
    ENDIF.
    ev_found = abap_true.

    mo_backend->read_quants( EXPORTING iv_warehouse = iv_warehouse
                                       iv_bin       = iv_bin
                             IMPORTING et_quant     = lt_quant
                                       ev_is_error  = lv_error
                                       et_message   = lt_message ).
    IF lv_error = abap_true.
      raise_error( it_message = lt_message
                   iv_default = |The stock on bin { iv_bin } could not be read| ).
    ENDIF.

    SORT lt_type.
    SORT lt_quant BY storage_type material batch su.
    LOOP AT lt_type INTO DATA(lv_type).
      DATA(lv_group) = |Bin { iv_bin } (storage type { lv_type })|.
      DATA(lv_lines) = lines( et_display ).
      LOOP AT lt_quant INTO DATA(ls_quant) WHERE storage_type = lv_type.
        INSERT material_line( iv_group   = lv_group
                              is_quant   = ls_quant
                              iv_with_su = abap_true ) INTO TABLE et_display.
      ENDLOOP.
      IF lines( et_display ) = lv_lines.
        INSERT VALUE #( group = lv_group
                        label = `The bin is empty` ) INTO TABLE et_display.
      ENDIF.
      cap( EXPORTING iv_group   = lv_group
           CHANGING  ct_display = et_display ).
    ENDLOOP.

  ENDMETHOD.

  METHOD answer_material.

    TYPES:
      BEGIN OF ty_s_total,
        category TYPE string,
        unit     TYPE string,
        quantity TYPE zcerp_if_wm_mob_si_backend=>ty_quantity,
      END OF ty_s_total.
    DATA lt_total   TYPE STANDARD TABLE OF ty_s_total WITH EMPTY KEY.
    DATA lt_quant   TYPE zcerp_if_wm_mob_si_backend=>ty_t_quant.
    DATA lv_error   TYPE abap_bool.
    DATA lt_message TYPE string_table.

    CLEAR: ev_found, et_display.

    mo_backend->read_quants( EXPORTING iv_warehouse = iv_warehouse
                                       iv_material  = iv_material
                             IMPORTING et_quant     = lt_quant
                                       ev_is_error  = lv_error
                                       et_message   = lt_message ).
    IF lv_error = abap_true.
      raise_error( it_message = lt_message
                   iv_default = |The stock of material { iv_material } could not be read| ).
    ENDIF.
    " the lookup said it is a material: no stock is an answer too
    ev_found = abap_true.

    DATA(lv_group) = |Stock of material { iv_material }|.
    IF lt_quant IS INITIAL.
      INSERT VALUE #( group = lv_group
                      label = `No stock in this warehouse` ) INTO TABLE et_display.
      RETURN.
    ENDIF.

    SORT lt_quant BY storage_type bin su batch.
    LOOP AT lt_quant INTO DATA(ls_quant).
      DATA(lv_details) = details( ls_quant ).
      IF ls_quant-su IS INITIAL.
        INSERT VALUE #( group      = lv_group
                        label      = |Bin { ls_quant-bin } ({ ls_quant-storage_type }){ lv_details }|
                        value      = quantity_text( ls_quant-quantity )
                        unit       = ls_quant-unit
                        link_kind  = z2ui5_if_mob_types=>c_kind-bin
                        link_value = ls_quant-bin ) INTO TABLE et_display.
      ELSE.
        INSERT VALUE #( group      = lv_group
                        label      = |SU { ls_quant-su } on bin { ls_quant-bin } ({ ls_quant-storage_type }){ lv_details }|
                        value      = quantity_text( ls_quant-quantity )
                        unit       = ls_quant-unit
                        link_kind  = z2ui5_if_mob_types=>c_kind-hu
                        link_value = ls_quant-su ) INTO TABLE et_display.
      ENDIF.

      READ TABLE lt_total ASSIGNING FIELD-SYMBOL(<ls_total>)
           WITH KEY category = ls_quant-stock_category unit = ls_quant-unit.
      IF sy-subrc <> 0.
        INSERT VALUE #( category = ls_quant-stock_category
                        unit     = ls_quant-unit ) INTO TABLE lt_total ASSIGNING <ls_total>.
      ENDIF.
      <ls_total>-quantity = <ls_total>-quantity + ls_quant-quantity.
    ENDLOOP.
    cap( EXPORTING iv_group   = lv_group
         CHANGING  ct_display = et_display ).

    DATA(lv_total_group) = |Total of material { iv_material }|.
    SORT lt_total BY category unit.
    LOOP AT lt_total INTO DATA(ls_total).
      INSERT VALUE #( group = lv_total_group
                      label = category_text( ls_total-category )
                      value = quantity_text( ls_total-quantity )
                      unit  = ls_total-unit ) INTO TABLE et_display.
    ENDLOOP.

  ENDMETHOD.

  METHOD answer_su.

    DATA lt_quant TYPE zcerp_if_wm_mob_si_backend=>ty_t_quant.
    DATA lv_type  TYPE string.
    DATA lv_bin   TYPE string.

    CLEAR: ev_found, et_display.

    mo_backend->read_su( EXPORTING iv_warehouse    = iv_warehouse
                                   iv_su           = iv_su
                         IMPORTING ev_found        = ev_found
                                   ev_storage_type = lv_type
                                   ev_bin          = lv_bin
                                   et_quant        = lt_quant ).
    IF ev_found = abap_false.
      RETURN.
    ENDIF.

    DATA(lv_su) = zabaputil_cl_util_util_context=>conv_alpha_out( iv_su ).
    DATA(lv_group) = |Storage unit { lv_su }|.
    IF lv_bin IS INITIAL.
      INSERT VALUE #( group = lv_group
                      label = `Bin`
                      value = `on no bin` ) INTO TABLE et_display.
    ELSE.
      INSERT VALUE #( group      = lv_group
                      label      = |Bin (storage type { lv_type })|
                      value      = lv_bin
                      link_kind  = z2ui5_if_mob_types=>c_kind-bin
                      link_value = lv_bin ) INTO TABLE et_display.
    ENDIF.

    IF lt_quant IS INITIAL.
      INSERT VALUE #( group = lv_group
                      label = `The storage unit is empty` ) INTO TABLE et_display.
      RETURN.
    ENDIF.

    DATA(lv_content) = |Content of storage unit { lv_su }|.
    LOOP AT lt_quant INTO DATA(ls_quant).
      INSERT material_line( iv_group   = lv_content
                            is_quant   = ls_quant
                            iv_with_su = abap_false ) INTO TABLE et_display.
    ENDLOOP.
    cap( EXPORTING iv_group   = lv_content
         CHANGING  ct_display = et_display ).

  ENDMETHOD.

  METHOD material_line.

    result = VALUE #( group      = iv_group
                      label      = |{ is_quant-material }{ details( is_quant ) }|
                      value      = quantity_text( is_quant-quantity )
                      unit       = is_quant-unit
                      link_kind  = z2ui5_if_mob_types=>c_kind-product
                      link_value = is_quant-material ).
    IF iv_with_su = abap_true AND is_quant-su IS NOT INITIAL.
      result-label = |{ result-label } in LE { is_quant-su }|.
    ENDIF.
    IF is_quant-material IS INITIAL.
      result-label = `Unknown material`.
      CLEAR: result-link_kind, result-link_value.
    ENDIF.

  ENDMETHOD.

  METHOD details.

    IF is_quant-batch IS NOT INITIAL.
      result = |{ result }, batch { is_quant-batch }|.
    ENDIF.
    IF is_quant-stock_category IS NOT INITIAL.
      result = |{ result }, { category_text( is_quant-stock_category ) }|.
    ENDIF.
    IF is_quant-available < is_quant-quantity.
      result = |{ result }, available { quantity_text( is_quant-available ) }|.
    ENDIF.

  ENDMETHOD.

  METHOD category_text.

    result = SWITCH #( iv_category
                       WHEN ``  THEN `unrestricted`
                       WHEN `Q` THEN `in quality inspection`
                       WHEN `S` THEN `blocked`
                       WHEN `R` THEN `returns`
                       ELSE |Stock category { iv_category }| ).

  ENDMETHOD.

  METHOD cap.

    DATA lv_count TYPE i.

    LOOP AT ct_display TRANSPORTING NO FIELDS WHERE group = iv_group.
      lv_count = lv_count + 1.
      IF lv_count > c_max_lines.
        DELETE ct_display INDEX sy-tabix.
      ENDIF.
    ENDLOOP.
    IF lv_count > c_max_lines.
      INSERT VALUE #( group = iv_group
                      label = |Only the first { c_max_lines } of { lv_count } lines| ) INTO TABLE ct_display.
    ENDIF.

  ENDMETHOD.

  METHOD quantity_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( iv_quantity ).

  ENDMETHOD.

  METHOD raise_error.

    RAISE EXCEPTION TYPE z2ui5_cx_mob_error
      EXPORTING
        text = COND #( WHEN it_message IS NOT INITIAL
                       THEN it_message[ 1 ]
                       ELSE iv_default ).

  ENDMETHOD.

ENDCLASS.
