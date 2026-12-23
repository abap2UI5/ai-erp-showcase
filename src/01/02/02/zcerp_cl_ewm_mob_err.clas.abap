"! Process "Faulty handling unit" in two kinds (build plan EWM-15):
"! <ul>
"! <li>HU_FAULT "Report faulty HU": the worker scans the handling unit,
"! chooses the reason and adds a text (- for none). The posting moves the
"! handling unit to the clarification bin of the warehouse, where nobody
"! works with it until it is cleared; reason and text go into the
"! messages of the posting and so into the application log of the
"! process.</li>
"! <li>HU_CLEAR "Clear faulty HU": the worker scans a handling unit on the
"! clarification bin and the bin it goes back to.</li>
"! </ul>
"! Set up per warehouse (z2ui5_if_mob_settings, on a system the table
"! zcerp_ewm_mob_par), process HU_FAULT: CLARIFICATION_BIN, the
"! clarification bin; REASONS, the reasons a worker may choose as a comma
"! separated list (not set up: c_default_reasons); PROCESS_TYPE, the
"! warehouse process type of the move - of HU_CLEAR its own, else that of
"! HU_FAULT. Without a clarification bin or a process type nothing is
"! posted. The handling unit is locked while it is moved, and it is not
"! moved while an open task takes it as its source.
"!
"! Protection against a repeated posting: a handling unit that is on the
"! clarification bin (on the bin it goes back to) already is not moved a
"! second time. The backend is reached through
"! zcerp_if_ewm_mob_err_backend only. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_ewm_mob_err DEFINITION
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
        fault TYPE string VALUE `HU_FAULT`,
        clear TYPE string VALUE `HU_CLEAR`,
      END OF c_id.

    CONSTANTS:
      BEGIN OF c_step,
        hu       TYPE string VALUE `HU`,
        reason   TYPE string VALUE `REASON`,
        text     TYPE string VALUE `TEXT`,
        dest_bin TYPE string VALUE `DEST_BIN`,
      END OF c_step.

    CONSTANTS:
      "! the objects of the process of its own
      BEGIN OF c_object,
        reason TYPE string VALUE `REASON`,
        text   TYPE string VALUE `TEXT`,
      END OF c_object.

    CONSTANTS:
      "! the settings of the process HU_FAULT
      BEGIN OF c_parameter,
        clarification_bin TYPE string VALUE `CLARIFICATION_BIN`,
        reasons           TYPE string VALUE `REASONS`,
      END OF c_parameter.

    "! the reasons when none are set up
    CONSTANTS c_default_reasons TYPE string VALUE `DAMG,LABL,WGHT,MIXD,QUAL`.
    "! typed for the text: there is none
    CONSTANTS c_no_text TYPE string VALUE `-`.

    "! @parameter iv_id       | a value of c_id
    "! @parameter io_backend  | the warehouse - not supplied:
    "!                          zcerp_cl_ewm_mob_err_backend (business-api)
    "! @parameter io_settings | clarification bin, reasons, process type -
    "!                          not supplied: zcerp_cl_ewm_mob_settings
    METHODS constructor
      IMPORTING
        iv_id       TYPE string
        io_backend  TYPE REF TO zcerp_if_ewm_mob_err_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

    "! What a reason code means, for the worker.
    "! @parameter result | initial: a code set up of one's own
    CLASS-METHODS reason_text
      IMPORTING
        iv_reason     TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mv_id       TYPE string.
    DATA mo_backend  TYPE REF TO zcerp_if_ewm_mob_err_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.

    METHODS clarification_bin
      IMPORTING
        iv_warehouse  TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS reasons
      IMPORTING
        iv_warehouse  TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS process_type
      IMPORTING
        iv_warehouse  TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS same
      IMPORTING
        iv_a          TYPE string
        iv_b          TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_err IMPLEMENTATION.

  METHOD constructor.

    mv_id = iv_id.
    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_err_backend( ).
    ENDIF.
    mo_settings = io_settings.
    IF mo_settings IS NOT BOUND.
      mo_settings = NEW zcerp_cl_ewm_mob_settings( ).
    ENDIF.

    INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-hu
                                        iv_object      = z2ui5_if_mob_types=>c_object-source_hu
                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                        iv_instruction = COND #( WHEN mv_id = c_id-fault
                                                                 THEN `Scan the faulty handling unit`
                                                                 ELSE `Scan the handling unit to clear` )
                                        io_logic       = me ) INTO TABLE mt_step.
    IF mv_id = c_id-fault.
      INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-reason
                                          iv_object      = c_object-reason
                                          it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) )
                                          iv_instruction = `Enter the reason`
                                          io_logic       = me ) INTO TABLE mt_step.
      INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = c_step-text
                                          iv_object      = c_object-text
                                          it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown )
                                                                    ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                          iv_instruction = `What is wrong? A few words - or - for nothing to add`
                                          iv_label       = `Description`
                                          io_logic       = me ) INTO TABLE mt_step.
    ELSE.
      INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-dest_bin
                                              iv_object      = z2ui5_if_mob_types=>c_object-dest_bin
                                              it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                              iv_instruction = `Scan the bin the handling unit goes back to`
                                              io_proposal    = me ) INTO TABLE mt_step.
    ENDIF.

  ENDMETHOD.

  METHOD reason_text.

    result = SWITCH #( to_upper( iv_reason )
                       WHEN `DAMG` THEN `damaged`
                       WHEN `LABL` THEN `label missing or unreadable`
                       WHEN `WGHT` THEN `weight wrong`
                       WHEN `MIXD` THEN `mixed or wrong content`
                       WHEN `QUAL` THEN `quality doubtful` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = mv_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = COND #( WHEN mv_id = c_id-fault THEN `Report faulty HU` ELSE `Clear faulty HU` )
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = COND #( WHEN mv_id = c_id-fault THEN 75 ELSE 76 )
                      s_default_profile = VALUE #(
                          t_object = VALUE #( verify     = abap_true
                                              changeable = abap_true
                                              ( object = z2ui5_if_mob_types=>c_object-source_hu )
                                              ( object = c_object-reason )
                                              ( object = c_object-text )
                                              ( object = z2ui5_if_mob_types=>c_object-dest_bin ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    " the bin is captured
    result-object = iv_object.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_instruction.

    IF iv_step = c_step-reason.
      DATA(lt_text) = VALUE string_table( ).
      LOOP AT reasons( is_context-warehouse ) INTO DATA(lv_reason).
        DATA(lv_text) = reason_text( lv_reason ).
        INSERT COND #( WHEN lv_text IS INITIAL THEN lv_reason ELSE |{ lv_reason } { lv_text }| ) INTO TABLE lt_text.
      ENDLOOP.
      result = |Enter the reason: { concat_lines_of( table = lt_text
                                                     sep   = `, ` ) }|.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_on_token.

    DATA(lv_value) = condense( is_token-value ).
    result-status = z2ui5_if_mob_types=>c_step_status-error.
    IF lv_value IS INITIAL.
      result-message = `Nothing was entered`.
      RETURN.
    ENDIF.

    CASE iv_step.

      WHEN c_step-hu.
        DATA(lv_clarification) = clarification_bin( is_context-warehouse ).
        IF lv_clarification IS INITIAL.
          result-message = |No clarification bin is set up for warehouse { is_context-warehouse }|.
          RETURN.
        ENDIF.
        TRY.
            DATA(lv_bin) = mo_backend->read_hu_bin( iv_warehouse = is_context-warehouse
                                                    iv_hu        = lv_value ).
          CATCH z2ui5_cx_mob_error INTO DATA(lx_hu).
            result-message = lx_hu->get_text( ).
            RETURN.
        ENDTRY.
        DATA(lv_there) = same( iv_a = lv_bin
                               iv_b = lv_clarification ).
        IF mv_id = c_id-fault AND lv_there = abap_true.
          result-message = |Handling unit { lv_value } is on the clarification bin { lv_clarification } already|.
          RETURN.
        ENDIF.
        IF mv_id = c_id-clear AND lv_there = abap_false.
          result-message = |Handling unit { lv_value } is on bin { lv_bin }, not on the clarification bin { lv_clarification }|.
          RETURN.
        ENDIF.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = to_upper( lv_value ).

      WHEN c_step-reason.
        DATA(lt_reason) = reasons( is_context-warehouse ).
        lv_value = to_upper( lv_value ).
        IF NOT line_exists( lt_reason[ table_line = lv_value ] ).
          result-message = |{ lv_value } is no reason - choose one of { concat_lines_of( table = lt_reason
                                                                                         sep   = `, ` ) }|.
          RETURN.
        ENDIF.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = lv_value.

      WHEN c_step-text.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = substring( val = lv_value
                                   len = nmin( val1 = strlen( lv_value )
                                               val2 = 132 ) ).

      WHEN OTHERS.
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text = |Step { iv_step } is not a step of process { mv_id }|.

    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA(lv_hu) = value_get( is_context = is_context
                             iv_object  = z2ui5_if_mob_types=>c_object-source_hu ).
    IF lv_hu IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `No handling unit scanned - nothing posted`.
    ENDIF.
    DATA(lv_clarification) = clarification_bin( is_context-warehouse ).
    DATA(lv_process_type) = process_type( is_context-warehouse ).
    IF lv_clarification IS INITIAL OR lv_process_type IS INITIAL.
      result-is_error = abap_true.
      INSERT |Clarification bin or warehouse process type not set up for warehouse { is_context-warehouse } - nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(lv_dest) = COND string( WHEN mv_id = c_id-fault
                                 THEN lv_clarification
                                 ELSE value_get( is_context = is_context
                                                 iv_object  = z2ui5_if_mob_types=>c_object-dest_bin ) ).
    IF lv_dest IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `No bin scanned - nothing posted`.
    ENDIF.
    IF mv_id = c_id-clear AND same( iv_a = lv_dest
                                    iv_b = lv_clarification ) = abap_true.
      result-is_error = abap_true.
      INSERT |{ lv_dest } is the clarification bin - scan the bin the handling unit goes back to| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(lv_reason) = value_get( is_context = is_context
                                 iv_object  = c_object-reason ).
    DATA(lv_text) = condense( VALUE #( is_context-t_value[ object = c_object-text ]-value OPTIONAL ) ).
    DATA(lv_group) = |Handling unit { lv_hu }|.

    " where is it now - on the destination it is moved already
    DATA(lv_now) = mo_backend->read_hu_bin( iv_warehouse = is_context-warehouse
                                            iv_hu        = lv_hu ).
    IF same( iv_a = lv_now
             iv_b = lv_dest ) = abap_true.
      INSERT COND string( WHEN mv_id = c_id-fault
                          THEN |Handling unit { lv_hu } is reported already and on the clarification bin { lv_dest } - nothing posted|
                          ELSE |Handling unit { lv_hu } is cleared already and on bin { lv_dest } - nothing posted| )
             INTO TABLE result-t_message.
      result-t_display = VALUE #( ( group = lv_group  label = `Storage bin`  value = lv_now ) ).
      RETURN.
    ENDIF.
    IF mv_id = c_id-clear AND same( iv_a = lv_now
                                    iv_b = lv_clarification ) = abap_false.
      result-is_error = abap_true.
      INSERT |Handling unit { lv_hu } is on bin { lv_now }, not on the clarification bin - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(lt_task) = mo_backend->read_open_tasks( iv_warehouse = is_context-warehouse
                                                 iv_hu        = lv_hu ).
    IF lt_task IS NOT INITIAL.
      result-is_error = abap_true.
      INSERT |Handling unit { lv_hu } has open warehouse tasks ({ concat_lines_of( table = lt_task
                                                                                  sep   = `, ` ) }) - | &&
             |they have to be confirmed or cancelled first. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(ls_move) = mo_backend->move( iv_warehouse    = is_context-warehouse
                                      iv_hu           = lv_hu
                                      iv_process_type = lv_process_type
                                      iv_dest_bin     = lv_dest ).
    result-is_error  = ls_move-is_error.
    result-t_message = ls_move-t_message.
    IF ls_move-is_error = abap_true.
      RETURN.
    ENDIF.

    IF mv_id = c_id-fault.
      DATA(lv_reason_text) = reason_text( lv_reason ).
      INSERT |Handling unit { lv_hu } reported faulty and moved from { lv_now } to the clarification bin { lv_dest } | &&
             |(warehouse task { ls_move-task })| INTO TABLE result-t_message.
      INSERT |Reason: { lv_reason }{ COND #( WHEN lv_reason_text IS NOT INITIAL THEN | { lv_reason_text }| ) }| &&
             |{ COND #( WHEN lv_text IS NOT INITIAL AND lv_text <> c_no_text THEN | - { lv_text }| ) }| INTO TABLE result-t_message.
      result-t_display = VALUE #( group = lv_group
                                  ( label = `From bin`       value = lv_now )
                                  ( label = `To bin`         value = lv_dest )
                                  ( label = `Reason`         value = lv_reason )
                                  ( label = `Warehouse task` value = ls_move-task ) ).
    ELSE.
      INSERT |Handling unit { lv_hu } cleared and moved from the clarification bin { lv_now } to { lv_dest } | &&
             |(warehouse task { ls_move-task })| INTO TABLE result-t_message.
      result-t_display = VALUE #( group = lv_group
                                  ( label = `From bin`       value = lv_now )
                                  ( label = `To bin`         value = lv_dest )
                                  ( label = `Warehouse task` value = ls_move-task ) ).
    ENDIF.

  ENDMETHOD.

  METHOD clarification_bin.

    result = to_upper( condense( mo_settings->get_parameter( iv_warehouse = iv_warehouse
                                                             iv_process   = c_id-fault
                                                             iv_name      = c_parameter-clarification_bin ) ) ).

  ENDMETHOD.

  METHOD reasons.

    DATA(lv_list) = mo_settings->get_parameter( iv_warehouse = iv_warehouse
                                                iv_process   = c_id-fault
                                                iv_name      = c_parameter-reasons ).
    IF lv_list IS INITIAL.
      lv_list = c_default_reasons.
    ENDIF.
    SPLIT to_upper( lv_list ) AT `,` INTO TABLE DATA(lt_raw).
    LOOP AT lt_raw INTO DATA(lv_raw).
      lv_raw = condense( lv_raw ).
      IF lv_raw IS NOT INITIAL.
        INSERT lv_raw INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD process_type.

    result = mo_settings->get_parameter( iv_warehouse = iv_warehouse
                                         iv_process   = mv_id
                                         iv_name      = z2ui5_if_mob_settings=>c_parameter-process_type ).
    IF result IS INITIAL.
      result = mo_settings->get_parameter( iv_warehouse = iv_warehouse
                                           iv_process   = c_id-fault
                                           iv_name      = z2ui5_if_mob_settings=>c_parameter-process_type ).
    ENDIF.

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO DATA(ls_value) WITH KEY object = iv_object.
    IF sy-subrc = 0.
      result = to_upper( condense( ls_value-value ) ).
    ENDIF.

  ENDMETHOD.

  METHOD same.

    result = xsdbool( iv_a IS NOT INITIAL
                  AND to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_a ) ) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_b ) ) ).

  ENDMETHOD.

ENDCLASS.
