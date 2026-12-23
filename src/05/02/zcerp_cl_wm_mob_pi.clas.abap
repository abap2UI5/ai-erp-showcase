"! Process "Physical inventory count" (id WM_PI_COUNT, kind POSTING): the
"! worker scans a bin of an active LE-WM inventory document, confirms the
"! material and enters the quantity counted - 0 for "nothing there"; the
"! count goes to the item of the inventory document.
"! <ul>
"! <li>the bin step takes a bin only when an item of an active document on
"! it is still to be counted</li>
"! <li>the material step takes a material that an open item of the bin
"! counts; it is left out when the open items of the bin expect it empty.
"! The camera counts the labels at this step: twelve cartons with the same
"! code in one picture are the material and the count 12</li>
"! <li>the count is blind: nothing is proposed. A count that is not the
"! book quantity is asked for once - the worker counts again and
"! confirms, or enters the new count</li>
"! <li>post( ) reads the items of the bin again and counts the first open
"! item of the material; an item that is counted already is not counted
"! again - so a repeated posting never counts twice. A bin with more open
"! items says so: scan it again for the next one</li>
"! </ul>
"! The backend is reached through zcerp_if_wm_mob_pi_backend only, the steps
"! (z2ui5_cl_mob_step_deleg) hand their scans to the process. Create the
"! instance per roundtrip: a bin is read once per roundtrip. Nothing of it
"! has run on an ERP system.
CLASS zcerp_cl_wm_mob_pi DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_step_logic.

    "! the id of the process
    CONSTANTS c_id TYPE string VALUE `WM_PI_COUNT`.

    CONSTANTS:
      BEGIN OF c_step,
        bin      TYPE string VALUE `BIN`,
        material TYPE string VALUE `MATERIAL`,
        quantity TYPE string VALUE `QUANTITY`,
      END OF c_step.

    "! the question when the count is not the book quantity
    CONSTANTS c_question_recount TYPE string VALUE `RECOUNT`.

    "! @parameter io_backend | the warehouse - not supplied: LE-WM through
    "!                         business-api (zcerp_cl_wm_mob_pi_backend)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_wm_mob_pi_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_buffer,
        warehouse TYPE string,
        bin       TYPE string,
        t_item    TYPE zcerp_if_wm_mob_pi_backend=>ty_t_item,
      END OF ty_s_buffer.
    TYPES ty_t_buffer TYPE STANDARD TABLE OF ty_s_buffer WITH EMPTY KEY.

    DATA mo_backend TYPE REF TO zcerp_if_wm_mob_pi_backend.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA mt_buffer  TYPE ty_t_buffer.

    " the items of a bin; raises when they cannot be read
    METHODS items_get
      IMPORTING
        iv_warehouse  TYPE string
        iv_bin        TYPE string
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_wm_mob_pi_backend=>ty_t_item
      RAISING
        z2ui5_cx_mob_error.

    " the first open item of a material on the bin - initial material:
    " the first open item that expects the bin empty
    METHODS open_item
      IMPORTING
        it_item     TYPE zcerp_if_wm_mob_pi_backend=>ty_t_item
        iv_material TYPE string
      EXPORTING
        ev_found    TYPE abap_bool
        es_item     TYPE zcerp_if_wm_mob_pi_backend=>ty_s_item.

    " whether an open item of the bin counts a material
    METHODS has_open_material
      IMPORTING
        it_item       TYPE zcerp_if_wm_mob_pi_backend=>ty_t_item
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS on_bin
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS on_material
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS on_quantity
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        iv_answer     TYPE string
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    METHODS quantity_text
      IMPORTING
        iv_quantity   TYPE zcerp_if_wm_mob_pi_backend=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_wm_mob_pi IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_wm_mob_pi_backend( ).
    ENDIF.

    mt_step = VALUE #(
        ( NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-bin
                                       iv_object      = z2ui5_if_mob_types=>c_object-source_bin
                                       it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                       iv_instruction = `Scan the bin that is counted`
                                       iv_label       = `Bin`
                                       io_logic       = me ) )
        ( NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-material
                                       iv_object      = z2ui5_if_mob_types=>c_object-product
                                       it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                       iv_instruction = `Scan material`
                                       iv_label       = `Material`
                                       io_logic       = me
                                       iv_count       = abap_true ) )
        ( NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-quantity
                                       iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                       it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                       iv_instruction = `Enter the counted quantity - 0 if there is nothing`
                                       io_logic       = me ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-wm
                      title             = `Count physical inventory`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 70
                      s_default_profile = VALUE #( t_object = VALUE #(
                          ( object = z2ui5_if_mob_types=>c_object-source_bin verify = abap_true changeable = abap_true )
                          ( object = z2ui5_if_mob_types=>c_object-product    verify = abap_true changeable = abap_true )
                          ( object = z2ui5_if_mob_types=>c_object-quantity   verify = abap_true changeable = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " the worker goes to the bins of the inventory list
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_instruction.

    " every step asks what it was created with
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_is_needed.

    result = abap_true.
    IF iv_step <> c_step-material.
      RETURN.
    ENDIF.

    " no material to confirm where the open items expect the bin empty
    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    IF lv_bin IS INITIAL.
      RETURN.
    ENDIF.
    result = has_open_material( items_get( iv_warehouse = is_context-warehouse
                                           iv_bin       = lv_bin ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_on_token.

    CASE iv_step.
      WHEN c_step-bin.
        result = on_bin( is_token   = is_token
                         is_context = is_context ).
      WHEN c_step-material.
        result = on_material( is_token   = is_token
                              is_context = is_context ).
      WHEN OTHERS.
        result = on_quantity( is_token   = is_token
                              iv_answer  = iv_answer
                              is_context = is_context ).
    ENDCASE.

  ENDMETHOD.

  METHOD on_bin.

    DATA(lv_bin) = to_upper( condense( is_token-value ) ).
    IF lv_bin IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `Nothing was scanned` ).
      RETURN.
    ENDIF.

    DATA(lt_item) = items_get( iv_warehouse = is_context-warehouse
                               iv_bin       = lv_bin ).
    IF lt_item IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |There is no physical inventory running for bin { lv_bin }| ).
      RETURN.
    ENDIF.
    IF NOT line_exists( lt_item[ counted = abap_false ] ).
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |Bin { lv_bin } is already counted| ).
      RETURN.
    ENDIF.

    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = lv_bin ).

  ENDMETHOD.

  METHOD on_material.

    DATA(lv_material) = to_upper( condense( is_token-value ) ).
    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    IF lv_bin IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `Scan the bin first` ).
      RETURN.
    ENDIF.

    open_item( EXPORTING it_item     = items_get( iv_warehouse = is_context-warehouse
                                                  iv_bin       = lv_bin )
                         iv_material = lv_material
               IMPORTING ev_found    = DATA(lv_found) ).
    IF lv_found = abap_false.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |Material { lv_material } is not to be counted on bin { lv_bin }| ).
      RETURN.
    ENDIF.

    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = lv_material ).

  ENDMETHOD.

  METHOD on_quantity.

    DATA lv_counted TYPE zcerp_if_wm_mob_pi_backend=>ty_quantity.

    DATA(lv_value) = condense( is_token-value ).
    TRY.
        lv_counted = lv_value.
      CATCH cx_sy_conversion_error.
        result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                          message = |{ lv_value } is not a quantity| ).
        RETURN.
    ENDTRY.
    IF lv_value IS INITIAL OR lv_counted < 0.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |{ lv_value } is not a quantity| ).
      RETURN.
    ENDIF.

    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    DATA(lv_material) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-product )-value.
    open_item( EXPORTING it_item     = items_get( iv_warehouse = is_context-warehouse
                                                  iv_bin       = lv_bin )
                         iv_material = lv_material
               IMPORTING ev_found    = DATA(lv_found)
                         es_item     = DATA(ls_item) ).
    IF lv_found = abap_false.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `Scan bin and material first` ).
      RETURN.
    ENDIF.

    DATA(lv_unit) = to_upper( condense( is_token-unit ) ).
    IF lv_unit IS INITIAL.
      lv_unit = ls_item-unit.
    ENDIF.
    IF lv_unit <> ls_item-unit.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |Please count in { ls_item-unit } - units are not converted| ).
      RETURN.
    ENDIF.

    " blind count: a difference to the book quantity is counted again
    IF lv_counted <> ls_item-book AND iv_answer = z2ui5_if_mob_types=>c_answer-no.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `Please recount and enter the quantity again` ).
      RETURN.
    ENDIF.
    IF lv_counted <> ls_item-book AND iv_answer <> z2ui5_if_mob_types=>c_answer-yes.
      result = VALUE #( status     = z2ui5_if_mob_types=>c_step_status-question
                        s_question = VALUE #( id   = c_question_recount
                                              text = |{ quantity_text( lv_counted ) } { lv_unit } differs from the book stock. | &&
                                                     |Recounted and correct?| ) ).
      RETURN.
    ENDIF.

    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = lv_value
                      unit   = lv_unit ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lv_counted  TYPE zcerp_if_wm_mob_pi_backend=>ty_quantity.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_bin) = to_upper( condense( value_get( is_context = is_context
                                                  iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value ) ).
    DATA(lv_material) = to_upper( condense( value_get( is_context = is_context
                                                       iv_object  = z2ui5_if_mob_types=>c_object-product )-value ) ).
    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    IF lv_bin IS INITIAL OR ls_quantity-value IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Not everything is scanned - nothing posted`.
    ENDIF.
    TRY.
        lv_counted = condense( ls_quantity-value ).
      CATCH cx_sy_conversion_error INTO DATA(lx_conversion).
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text     = |{ ls_quantity-value } is not a quantity - nothing posted|
            previous = lx_conversion.
    ENDTRY.

    " read again: an item a repeated attempt counted already is not open
    DATA(lt_item) = items_get( iv_warehouse = is_context-warehouse
                               iv_bin       = lv_bin
                               iv_fresh     = abap_true ).
    open_item( EXPORTING it_item     = lt_item
                         iv_material = lv_material
               IMPORTING ev_found    = DATA(lv_found)
                         es_item     = DATA(ls_item) ).
    IF lv_found = abap_false.
      result-is_error = abap_true.
      INSERT |On bin { lv_bin } { COND #( WHEN lv_material IS NOT INITIAL THEN |material { lv_material } is| ELSE `nothing is` ) } | &&
             |left to count - the count may already be posted. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    mo_backend->count( EXPORTING iv_warehouse = is_context-warehouse
                                 is_count     = VALUE #( document = ls_item-document
                                                         item     = ls_item-item
                                                         material = ls_item-material
                                                         plant    = ls_item-plant
                                                         batch    = ls_item-batch
                                                         category = ls_item-category
                                                         su       = ls_item-su
                                                         quantity = lv_counted
                                                         unit     = ls_item-unit
                                                         zero     = xsdbool( lv_counted = 0 ) )
                       IMPORTING ev_is_error  = lv_is_error
                                 et_message   = lt_message ).
    result-is_error = lv_is_error.
    IF lv_is_error = abap_true.
      result-t_message = lt_message.
      RETURN.
    ENDIF.

    DATA(lv_what) = COND string( WHEN ls_item-material IS INITIAL THEN `empty`
                                 WHEN lv_counted = 0             THEN |{ ls_item-material }: nothing there|
                                 ELSE |{ ls_item-material }: { quantity_text( lv_counted ) } { ls_item-unit }| ).
    INSERT |Bin { lv_bin } counted - { lv_what } (inventory document { ls_item-document }/{ ls_item-item })|
           INTO TABLE result-t_message.

    DATA(lv_group) = |Bin { lv_bin } ({ ls_item-storage_type })|.
    result-t_display = VALUE #( ( group = lv_group
                                  label = `Inventory document`
                                  value = |{ ls_item-document } / { ls_item-item }| )
                                ( group = lv_group
                                  label = `Material`
                                  value = COND #( WHEN ls_item-material IS INITIAL THEN `Bin empty` ELSE ls_item-material ) )
                                ( group = lv_group
                                  label = `Counted`
                                  value = quantity_text( lv_counted )
                                  unit  = ls_item-unit ) ).
    IF ls_item-batch IS NOT INITIAL.
      INSERT VALUE #( group = lv_group
                      label = `Batch`
                      value = ls_item-batch ) INTO TABLE result-t_display.
    ENDIF.
    IF ls_item-su IS NOT INITIAL.
      INSERT VALUE #( group = lv_group
                      label = `Storage unit`
                      value = ls_item-su ) INTO TABLE result-t_display.
    ENDIF.

    " what is left on the bin: the counted item is open no more
    DATA(lv_open) = 0.
    LOOP AT lt_item TRANSPORTING NO FIELDS WHERE counted = abap_false.
      lv_open = lv_open + 1.
    ENDLOOP.
    lv_open = lv_open - 1.
    IF lv_open > 0.
      INSERT |On bin { lv_bin } { COND #( WHEN lv_open = 1 THEN `one item is` ELSE |{ lv_open } items are| ) } | &&
             |still to be counted - scan the bin again| INTO TABLE result-t_message.
      INSERT VALUE #( group      = lv_group
                      label      = `Still open`
                      value      = |{ lv_open }|
                      link_kind  = z2ui5_if_mob_types=>c_kind-bin
                      link_value = lv_bin ) INTO TABLE result-t_display.
    ENDIF.

  ENDMETHOD.

  METHOD items_get.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_bin) = to_upper( condense( iv_bin ) ).
    IF iv_fresh = abap_false.
      READ TABLE mt_buffer INTO DATA(ls_buffer) WITH KEY warehouse = iv_warehouse
                                                         bin       = lv_bin.
      IF sy-subrc = 0.
        result = ls_buffer-t_item.
        RETURN.
      ENDIF.
    ENDIF.

    mo_backend->read_items( EXPORTING iv_warehouse = iv_warehouse
                                      iv_bin       = lv_bin
                            IMPORTING et_item      = result
                                      ev_is_error  = lv_is_error
                                      et_message   = lt_message ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = COND #( WHEN lt_message IS NOT INITIAL
                         THEN lt_message[ 1 ]
                         ELSE |The physical inventory of bin { lv_bin } could not be read| ).
    ENDIF.

    DELETE mt_buffer WHERE warehouse = iv_warehouse AND bin = lv_bin.
    INSERT VALUE #( warehouse = iv_warehouse
                    bin       = lv_bin
                    t_item    = result ) INTO TABLE mt_buffer.

  ENDMETHOD.

  METHOD open_item.

    CLEAR: ev_found, es_item.
    LOOP AT it_item INTO DATA(ls_item) WHERE counted = abap_false.
      IF to_upper( ls_item-material ) = to_upper( iv_material ).
        ev_found = abap_true.
        es_item  = ls_item.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD has_open_material.

    LOOP AT it_item TRANSPORTING NO FIELDS WHERE counted = abap_false AND material IS NOT INITIAL.
      result = abap_true.
      RETURN.
    ENDLOOP.

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO result WITH KEY object = iv_object.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD quantity_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( iv_quantity ).

  ENDMETHOD.

ENDCLASS.
