"! <p class="shorttext synchronized" lang="en">Mobile SDK - the log of a posting</p>
"!
"! Builds the application log of one posting of the mobile solution on the
"! log of technical-api (zabaputil_cl_util_util_log): the context of the
"! work - warehouse, resource, device, warehouse task and attempt - as
"! information, the values the worker collected, and the messages of the
"! posting.
"!
"! The log is found by object, subobject and external id: the subobject is
"! the id of the process (the log object the application names needs a
"! subobject per process),
"! the external id the most specific document of the work - the warehouse
"! order, else the warehouse task.
CLASS z2ui5_cl_mob_post_log DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The log of a posting, not saved yet.
    "! @parameter is_context | the work that was posted
    "! @parameter is_info    | what the process said about itself
    "! @parameter is_result  | what the posting reported
    "! @parameter result     | always bound; an error when the posting failed,
    "!                         a success otherwise - also without messages
    METHODS build
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        is_info       TYPE z2ui5_if_mob_types=>ty_s_process_info
        is_result     TYPE z2ui5_if_mob_types=>ty_s_post_result
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_util_log.

    "! The external id the log is found by: the warehouse order, else the
    "! warehouse task
    METHODS external_id
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE string.

    "! Builds the log and writes it to the application log of the system,
    "! through a database connection of its own - it survives a rollback of
    "! the posting. A log never interrupts the worker: nothing is raised.
    "! @parameter iv_object | the object of the application log
    METHODS save
      IMPORTING
        iv_object  TYPE clike
        is_context TYPE z2ui5_if_mob_types=>ty_s_context
        is_info    TYPE z2ui5_if_mob_types=>ty_s_process_info
        is_result  TYPE z2ui5_if_mob_types=>ty_s_post_result.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS z2ui5_cl_mob_post_log IMPLEMENTATION.

  METHOD build.

    result = NEW #( ).

    IF is_context-warehouse IS NOT INITIAL.
      result->info( |Warehouse: { is_context-warehouse }| ).
    ENDIF.
    IF is_context-resource IS NOT INITIAL.
      result->info( |Resource: { is_context-resource }| ).
    ENDIF.
    IF is_context-device IS NOT INITIAL.
      result->info( |Device: { is_context-device }| ).
    ENDIF.
    IF is_context-warehouse_order IS NOT INITIAL AND is_context-warehouse_task IS NOT INITIAL.
      result->info( |Warehouse task: { is_context-warehouse_task }| ).
    ENDIF.
    IF is_context-attempt_id IS NOT INITIAL.
      result->info( |Attempt: { is_context-attempt_id }| ).
    ENDIF.

    LOOP AT is_context-t_value INTO DATA(ls_value).
      result->info( |{ ls_value-object }: { ls_value-value } { ls_value-unit }| ).
    ENDLOOP.
    LOOP AT is_context-t_item INTO DATA(ls_item).
      LOOP AT ls_item-t_value INTO ls_value.
        result->info( |Item { ls_item-item } { ls_value-object }: { ls_value-value } { ls_value-unit }| ).
      ENDLOOP.
    ENDLOOP.

    LOOP AT is_result-t_message INTO DATA(lv_text).
      IF is_result-is_error = abap_true.
        result->error( lv_text ).
      ELSE.
        result->success( lv_text ).
      ENDIF.
    ENDLOOP.

    IF is_result-t_message IS INITIAL.
      IF is_result-is_error = abap_true.
        result->error( |{ is_info-title }: the posting failed| ).
      ELSE.
        result->success( |{ is_info-title }: posted| ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD external_id.

    result = COND #( WHEN is_context-warehouse_order IS NOT INITIAL
                     THEN is_context-warehouse_order
                     ELSE is_context-warehouse_task ).

  ENDMETHOD.

  METHOD save.

    TRY.
        build( is_context = is_context
               is_info    = is_info
               is_result  = is_result )->bal_save( object               = iv_object
                                                   subobject            = is_info-id
                                                   id                   = external_id( is_context )
                                                   with_commit          = abap_false
                                                   second_db_connection = abap_true ).
      CATCH cx_root.
        " the log never interrupts its caller
        RETURN.
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
