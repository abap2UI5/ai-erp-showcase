"! Process "Move storage unit" (WM-03): a storage unit is put on another
"! bin. The worker scans the storage unit - its bin and content are shown
"! with the next step - and the destination bin; nothing is proposed, both
"! steps capture what is scanned. post( ) moves the storage unit with a
"! transfer order of the movement type c_movement_type (set up per
"! warehouse: MOVEMENT_TYPE of zcerp_cl_wm_mob_settings) and confirms it at
"! once.
"!
"! Protection against a repeated posting: post( ) reads the storage unit
"! again - on the destination bin already, nothing is posted; with an open
"! transfer order LE-WM refuses the second one. The backend is reached
"! through zcerp_if_wm_mob_su_backend only. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_wm_mob_su DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step_hint.

    "! the id of the process
    CONSTANTS c_id TYPE string VALUE `WM_SU_MOVE`.

    "! the WM movement type when none is set up: 999, manual movement
    CONSTANTS c_movement_type TYPE string VALUE `999`.

    CONSTANTS:
      BEGIN OF c_step,
        source_hu TYPE string VALUE `SOURCE_HU`,
        dest_bin  TYPE string VALUE `DEST_BIN`,
      END OF c_step.

    "! @parameter io_backend  | LE-WM - not supplied: zcerp_cl_wm_mob_su_backend
    "! @parameter io_settings | not supplied: zcerp_cl_wm_mob_settings
    METHODS constructor
      IMPORTING
        io_backend  TYPE REF TO zcerp_if_wm_mob_su_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_backend  TYPE REF TO zcerp_if_wm_mob_su_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.
    " the cache of one roundtrip: the hint of the storage unit mv_su_key
    DATA mv_su_key   TYPE string.
    DATA mv_su_hint  TYPE string.

    " the collected value of an object; raises when it is missing
    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    " the content of a storage unit in one line: `80 PC P-100`
    METHODS content_text
      IMPORTING
        is_su         TYPE zcerp_if_wm_mob_su_backend=>ty_s_su
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_wm_mob_su IMPLEMENTATION.

  METHOD constructor.

    mo_backend = COND #( WHEN io_backend IS BOUND THEN io_backend ELSE NEW zcerp_cl_wm_mob_su_backend( ) ).
    mo_settings = COND #( WHEN io_settings IS BOUND THEN io_settings ELSE NEW zcerp_cl_wm_mob_settings( ) ).

    " capture mode: get_proposal proposes nothing, so each step takes what
    " is scanned
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-source_hu
                                            iv_object      = z2ui5_if_mob_types=>c_object-source_hu
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                            iv_instruction = `Scan storage unit`
                                            iv_label       = `Storage unit`
                                            io_proposal    = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-dest_bin
                                         iv_object      = z2ui5_if_mob_types=>c_object-dest_bin
                                         it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                         iv_instruction = `Scan destination bin`
                                         io_proposal    = me
                                         io_hint        = me ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-wm
                      title             = `Move storage unit`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 30
                      s_default_profile = VALUE #(
                          t_object = VALUE #( ( object     = z2ui5_if_mob_types=>c_object-source_hu
                                                verify     = abap_true
                                                changeable = abap_true )
                                              ( object     = z2ui5_if_mob_types=>c_object-dest_bin
                                                verify     = abap_true
                                                changeable = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " ad-hoc work: there is nothing to fetch, the worker brings it
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    " nothing is proposed: the steps capture
    result-object = iv_object.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_hint~get_hint.

    DATA ls_su TYPE zcerp_if_wm_mob_su_backend=>ty_s_su.

    IF iv_step <> c_step-dest_bin.
      RETURN.
    ENDIF.
    DATA(lv_su) = condense( VALUE #( is_context-t_value[ object = z2ui5_if_mob_types=>c_object-source_hu ]-value OPTIONAL ) ).
    IF lv_su IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lv_key) = |{ is_context-warehouse }/{ lv_su }|.
    IF lv_key <> mv_su_key.
      mo_backend->read_su( EXPORTING iv_warehouse = is_context-warehouse
                                     iv_su        = lv_su
                           IMPORTING es_su        = ls_su
                                     ev_is_error  = DATA(lv_is_error) ).
      mv_su_key  = lv_key.
      mv_su_hint = COND #( WHEN lv_is_error = abap_false
                           THEN |SU { ls_su-su } on { ls_su-type }/{ ls_su-bin }: { content_text( ls_su ) }| ).
    ENDIF.
    result = mv_su_hint.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA ls_su       TYPE zcerp_if_wm_mob_su_backend=>ty_s_su.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.
    DATA lv_order    TYPE string.

    DATA(lv_su)  = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_hu ).
    DATA(ls_dest) = zcerp_cl_wm_mob_util=>bin_find( iv_warehouse = is_context-warehouse
                                                    iv_bin       = value_get( is_context = is_context
                                                                              iv_object  = z2ui5_if_mob_types=>c_object-dest_bin ) ).
    DATA(lv_movement_type) = mo_settings->get_parameter( iv_warehouse = is_context-warehouse
                                                         iv_process   = c_id
                                                         iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-movement_type ).
    IF lv_movement_type IS INITIAL.
      lv_movement_type = c_movement_type.
    ENDIF.

    " 1. where is it now - on the destination bin it is moved already, by
    " an earlier attempt or by someone else
    mo_backend->read_su( EXPORTING iv_warehouse = is_context-warehouse
                                   iv_su        = lv_su
                         IMPORTING es_su        = ls_su
                                   ev_is_error  = lv_is_error
                                   et_message   = lt_message ).
    IF lv_is_error = abap_true.
      result-is_error  = abap_true.
      result-t_message = lt_message.
      RETURN.
    ENDIF.
    DATA(lv_group) = |Storage unit { ls_su-su }|.
    IF ls_su-type = ls_dest-type AND ls_su-bin = ls_dest-bin.
      INSERT |Storage unit { ls_su-su } is already on { ls_su-type }/{ ls_su-bin } - nothing posted| INTO TABLE result-t_message.
      result-t_display = VALUE #( ( group = lv_group label = `Bin` value = |{ ls_su-type }/{ ls_su-bin }| ) ).
      RETURN.
    ENDIF.

    " 2. move and confirm - LE-WM refuses a storage unit with an open order
    mo_backend->move( EXPORTING iv_warehouse     = is_context-warehouse
                                iv_su            = ls_su-su
                                iv_movement_type = lv_movement_type
                                iv_dest_type     = ls_dest-type
                                iv_dest_bin      = ls_dest-bin
                      IMPORTING ev_order         = lv_order
                                ev_is_error      = lv_is_error
                                et_message       = lt_message ).
    result-is_error = lv_is_error.
    IF lv_is_error = abap_true.
      INSERT |Storage unit { ls_su-su } not moved - nothing posted| INTO TABLE result-t_message.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    INSERT |Storage unit { ls_su-su } moved from { ls_su-type }/{ ls_su-bin } to { ls_dest-type }/{ ls_dest-bin } (transfer order { lv_order })|
           INTO TABLE result-t_message.
    result-t_display = VALUE #( ( group = lv_group label = `Source bin`        value = |{ ls_su-type }/{ ls_su-bin }| )
                                ( group = lv_group label = `Dest. bin`       value = |{ ls_dest-type }/{ ls_dest-bin }| )
                                ( group = lv_group label = `Transfer order` value = lv_order ) ).
    LOOP AT ls_su-t_content INTO DATA(ls_content).
      INSERT VALUE #( group = lv_group
                      label = COND #( WHEN ls_content-batch IS INITIAL THEN ls_content-material
                                      ELSE |{ ls_content-material } / { ls_content-batch }| )
                      value = ls_content-quantity
                      unit  = ls_content-unit ) INTO TABLE result-t_display.
    ENDLOOP.

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO DATA(ls_value) WITH KEY object = iv_object.
    IF sy-subrc <> 0 OR ls_value-value IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |{ iv_object } is not scanned - nothing posted|.
    ENDIF.
    result = condense( ls_value-value ).

  ENDMETHOD.

  METHOD content_text.

    LOOP AT is_su-t_content INTO DATA(ls_content).
      result = COND #( WHEN result IS INITIAL THEN `` ELSE |{ result }, | ) &&
               |{ ls_content-quantity } { ls_content-unit } { ls_content-material }|.
    ENDLOOP.
    IF result IS INITIAL.
      result = `empty`.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
