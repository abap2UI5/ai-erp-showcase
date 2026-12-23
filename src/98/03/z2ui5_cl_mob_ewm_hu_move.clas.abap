"! <p class="shorttext synchronized" lang="en">Mobile SDK apps EWM - move a handling unit</p>
"!
"! A posting built from two standard steps (z2ui5_cl_mob_step_verify):
"! scan the handling unit, scan the destination bin, post with F4. Nothing
"! is proposed - the worker decides both. The move itself is the business
"! of the warehouse system of the application (z2ui5_if_mob_ewm_backend).
CLASS z2ui5_cl_mob_ewm_hu_move DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.

    CONSTANTS c_id TYPE string VALUE `MOVE_HU`.

    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO z2ui5_if_mob_ewm_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO z2ui5_if_mob_ewm_backend.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS z2ui5_cl_mob_ewm_hu_move IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = `SOURCE_HU`
                                         iv_object      = z2ui5_if_mob_types=>c_object-source_hu
                                         it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                         iv_instruction = `Scan the handling unit to move`
                                         iv_label       = `Handling unit`
                                         io_proposal    = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = `DEST_BIN`
                                         iv_object      = z2ui5_if_mob_types=>c_object-dest_bin
                                         it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                         iv_instruction = `Scan the destination bin`
                                         iv_label       = `Destination bin`
                                         io_proposal    = me ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      title             = `Move handling unit`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      area              = z2ui5_if_mob_ewm_backend=>c_area
                      sort              = 20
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

    " the worker picks the handling unit - there is no work to fetch
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    " nothing is proposed
    result-object = iv_object.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA(lv_hu)   = to_upper( value_get( is_context = is_context
                                         iv_object  = z2ui5_if_mob_types=>c_object-source_hu ) ).
    DATA(lv_dest) = to_upper( value_get( is_context = is_context
                                         iv_object  = z2ui5_if_mob_types=>c_object-dest_bin ) ).

    DATA(ls_hu) = mo_backend->hu_read( iv_warehouse = is_context-warehouse
                                       iv_hu        = lv_hu ).
    IF ls_hu-hu IS INITIAL.
      result-is_error = abap_true.
      INSERT |Handling unit { lv_hu } is not known - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF ls_hu-bin = lv_dest.
      INSERT |Handling unit { lv_hu } already is on bin { lv_dest } - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(lv_task) = mo_backend->hu_move( iv_warehouse = is_context-warehouse
                                         iv_hu        = lv_hu
                                         iv_bin       = lv_dest
                                         iv_attempt   = is_context-attempt_id ).
    INSERT |Handling unit { lv_hu } moved from { ls_hu-bin } to { lv_dest } (task { lv_task })| INTO TABLE result-t_message.
    result-t_display = VALUE #( ( group = |Handling unit { lv_hu }|
                                  label = `From bin`
                                  value = ls_hu-bin )
                                ( group = |Handling unit { lv_hu }|
                                  label = `To bin`
                                  value = lv_dest )
                                ( group = |Handling unit { lv_hu }|
                                  label = `Task`
                                  value = lv_task ) ).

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

ENDCLASS.
