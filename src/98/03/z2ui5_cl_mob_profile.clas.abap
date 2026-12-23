"! The verification profile of a warehouse and a process: which objects
"! the worker has to confirm by a scan, which of them may differ from the
"! proposal, and which steps may be scanned ahead.
"!
"! The profile is the default profile the process names in describe( ),
"! with what the warehouse set up laid over it
"! (z2ui5_if_mob_settings->get_profile): a row set up for an object or a
"! step replaces the default row of the same object or step, a row for an
"! object or step the default does not name is added. Once the work names
"! its warehouse process type, what the warehouse set up for that process
"! type is laid over the result in the same way
"! (z2ui5_if_mob_settings_pt) - the process type wins over the process.
CLASS z2ui5_cl_mob_profile DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The profile to work with: the default profile of the process
    "! (s_default_profile) with the rows set up laid over it, warehouse and
    "! process_type filled in. No backend call.
    "! @parameter iv_warehouse    | the warehouse number
    "! @parameter is_process      | what the process said in describe( )
    "! @parameter io_settings     | what the warehouse set up - not bound:
    "!                              the default profile alone
    "! @parameter iv_process_type | the warehouse process type of the work,
    "!                              where it is known - not supplied or
    "!                              initial: the process id stands in for it
    METHODS get
      IMPORTING
        iv_warehouse    TYPE clike
        is_process      TYPE z2ui5_if_mob_types=>ty_s_process_info
        io_settings     TYPE REF TO z2ui5_if_mob_settings OPTIONAL
        iv_process_type TYPE clike OPTIONAL
      RETURNING
        VALUE(result)   TYPE z2ui5_if_mob_types=>ty_s_profile.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! A row set up replaces the row of the same object or step, or is added
    METHODS rows_lay_over
      IMPORTING
        is_set_up  TYPE z2ui5_if_mob_types=>ty_s_profile
      CHANGING
        cs_profile TYPE z2ui5_if_mob_types=>ty_s_profile.
ENDCLASS.


CLASS z2ui5_cl_mob_profile IMPLEMENTATION.

  METHOD get.

    result = is_process-s_default_profile.
    result-warehouse    = iv_warehouse.
    DATA(lv_type_known) = xsdbool( iv_process_type IS SUPPLIED AND iv_process_type IS NOT INITIAL ).
    result-process_type = COND #( WHEN lv_type_known = abap_true
                                  THEN iv_process_type
                                  ELSE is_process-id ).

    IF io_settings IS NOT BOUND.
      RETURN.
    ENDIF.

    rows_lay_over( EXPORTING is_set_up  = io_settings->get_profile( iv_warehouse = iv_warehouse
                                                                    iv_process   = is_process-id )
                   CHANGING  cs_profile = result ).

    " the rows of the warehouse process type come last and win
    IF lv_type_known = abap_true AND io_settings IS INSTANCE OF z2ui5_if_mob_settings_pt.
      DATA(li_by_type) = CAST z2ui5_if_mob_settings_pt( io_settings ).
      rows_lay_over( EXPORTING is_set_up  = li_by_type->get_profile_by_type( iv_warehouse    = iv_warehouse
                                                                             iv_process_type = iv_process_type )
                     CHANGING  cs_profile = result ).
    ENDIF.

  ENDMETHOD.

  METHOD rows_lay_over.

    LOOP AT is_set_up-t_object INTO DATA(ls_object).
      ls_object-object = to_upper( condense( ls_object-object ) ).
      DELETE cs_profile-t_object WHERE object = ls_object-object.
      INSERT ls_object INTO TABLE cs_profile-t_object.
    ENDLOOP.

    LOOP AT is_set_up-t_step INTO DATA(ls_step).
      ls_step-step = to_upper( condense( ls_step-step ) ).
      DELETE cs_profile-t_step WHERE step = ls_step-step.
      INSERT ls_step INTO TABLE cs_profile-t_step.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
