"! Finds, creates and calls the customer exit (z2ui5_if_mob_exit) - the pattern
"! of abap2UI5's z2ui5_cl_ui5_user_exit, without a BAdI. The framework
"! talks to this class only: it sets the defaults, then calls the customer
"! class when there is one.
"!
"! The customer class is looked up and created once per session by the
"! interface it implements (technical-api, rtti_create_by_intf). No
"! implementing class is the normal case and means the defaults. A class that was found but cannot be created, and more than
"! one implementing class, are errors - the framework never falls back to
"! the defaults silently when an installation configured an exit.
CLASS z2ui5_cl_mob_exit DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.

    "! The exit of this session. The first call looks the customer class
    "! up and creates it; the result is kept, so later calls cost nothing.
    "! A lookup that could not be made (no class repository, a transient
    "! error) is not kept: this call answers with the defaults and the
    "! next one asks again.
    "! @parameter result      | always bound
    "! @raising z2ui5_cx_mob_error | more than one class implements
    "!                          z2ui5_if_mob_exit, or the one that does cannot
    "!                          be created - nothing is kept then
    CLASS-METHODS get_instance
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_mob_exit
      RAISING
        z2ui5_cx_mob_error.

    "! Installs an exit without the lookup - for tests and for a host
    "! without a class repository. It stays until reset( ).
    "! @parameter io_exit | the exit to call; not bound: the defaults only
    "! @parameter result  | the instance get_instance( ) answers from now on
    CLASS-METHODS set_instance
      IMPORTING
        io_exit       TYPE REF TO z2ui5_if_mob_exit OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_mob_exit.

    "! Forgets the exit: the next get_instance( ) looks it up again.
    CLASS-METHODS reset.

    "! The name of the customer class in use - initial: the defaults.
    METHODS get_exit_class
      RETURNING
        VALUE(result) TYPE string.

    "! Before the menu is built: the customer class may add processes or
    "! remove some. Without a customer class ct_process stays as it is.
    "! @parameter iv_warehouse | the warehouse number, may be initial
    "! @parameter ct_process   | the processes the application names
    METHODS processes
      IMPORTING
        iv_warehouse TYPE string
      CHANGING
        ct_process   TYPE z2ui5_cl_mob_registry=>ty_t_process.

    "! After a scan the flow accepted. cs_change is set to the defaults
    "! (nothing rejected, no message) before the customer class sees it.
    "! @parameter is_context | the context as it would be after the scan
    "! @parameter it_token   | the token candidates of the scan
    "! @parameter cs_change  | what the customer class decided
    METHODS after_scan
      IMPORTING
        is_context TYPE z2ui5_if_mob_types=>ty_s_context
        it_token   TYPE z2ui5_if_mob_types=>ty_t_token
      CHANGING
        cs_change  TYPE z2ui5_if_mob_types=>ty_s_exit_scan.

    "! Before a posting. cs_change is set to the defaults (not cancelled,
    "! no message) before the customer class sees it.
    "! @parameter is_context | the finished work
    "! @parameter cs_change  | what the customer class decided
    METHODS before_post
      IMPORTING
        is_context TYPE z2ui5_if_mob_types=>ty_s_context
      CHANGING
        cs_change  TYPE z2ui5_if_mob_types=>ty_s_exit_before_post.

    "! After a posting. cs_change is set to the defaults (no message)
    "! before the customer class sees it.
    "! @parameter is_context | the work that was posted
    "! @parameter is_result  | what the posting reported
    "! @parameter cs_change  | what the customer class decided
    METHODS after_post
      IMPORTING
        is_context TYPE z2ui5_if_mob_types=>ty_s_context
        is_result  TYPE z2ui5_if_mob_types=>ty_s_post_result
      CHANGING
        cs_change  TYPE z2ui5_if_mob_types=>ty_s_exit_after_post.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " latched together with an ANSWERED lookup only (see get_instance)
    CLASS-DATA go_me TYPE REF TO z2ui5_cl_mob_exit.

    DATA mi_exit  TYPE REF TO z2ui5_if_mob_exit.
    DATA mv_class TYPE string.

    " the one implementing class, created - not bound when there is none.
    " ev_answered = abap_false: the repository could not be asked
    CLASS-METHODS exit_create
      EXPORTING
        ev_answered   TYPE abap_bool
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_exit
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS z2ui5_cl_mob_exit IMPLEMENTATION.

  METHOD get_instance.

    DATA lv_answered TYPE abap_bool.

    IF go_me IS BOUND.
      result = go_me.
      RETURN.
    ENDIF.

    " fails closed: an exception here leaves nothing latched, so the next
    " call tries again instead of running on the defaults
    DATA(li_exit) = exit_create( IMPORTING ev_answered = lv_answered ).

    result = NEW #( ).
    result->mi_exit = li_exit.

    IF lv_answered = abap_true.
      go_me = result.
    ENDIF.

  ENDMETHOD.

  METHOD set_instance.

    go_me = NEW #( ).
    go_me->mi_exit = io_exit.
    result = go_me.

  ENDMETHOD.

  METHOD reset.

    CLEAR go_me.

  ENDMETHOD.

  METHOD get_exit_class.

    " an exit that was installed and not looked up is named when somebody asks
    IF mv_class IS INITIAL AND mi_exit IS BOUND.
      mv_class = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( mi_exit ).
    ENDIF.
    result = mv_class.

  ENDMETHOD.

  METHOD exit_create.

    " the interface name comes from a typed reference, not from a literal:
    " the compiler and a namespace rename both see it
    DATA li_exit   TYPE REF TO z2ui5_if_mob_exit.
    DATA lv_intf   TYPE string.
    DATA lo_object TYPE REF TO object.

    CLEAR ev_answered.

    TRY.
        lv_intf = zabaputil_cl_util_util_context=>rtti_get_ref_type_name( li_exit ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    TRY.
        " technical-api never picks one of several classes - which one the
        " lookup names first differs between systems, and a transport would
        " silently change the exit in use - and creates only a class that
        " implements the interface
        lo_object = zabaputil_cl_util_util_context=>rtti_create_by_intf( lv_intf ).
        ev_answered = abap_true.
      CATCH zabaputil_cx_util_util_error INTO DATA(lx_error).
        " more than one class, or the one cannot be created
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text     = |Customer exit cannot be used: { lx_error->get_text( ) }|
            previous = lx_error.
      CATCH cx_root.
        " a repository that cannot be read is not the answer "no exit":
        " nothing is latched, the next call asks again
        RETURN.
    ENDTRY.

    IF lo_object IS BOUND.
      result ?= lo_object.
    ENDIF.

  ENDMETHOD.

  METHOD processes.

    IF mi_exit IS BOUND.
      mi_exit->processes( EXPORTING iv_warehouse = iv_warehouse
                          CHANGING  ct_process   = ct_process ).
    ENDIF.

  ENDMETHOD.

  METHOD after_scan.

    CLEAR cs_change.
    IF mi_exit IS BOUND.
      mi_exit->after_scan( EXPORTING is_context = is_context
                                     it_token   = it_token
                           CHANGING  cs_change  = cs_change ).
    ENDIF.

  ENDMETHOD.

  METHOD before_post.

    CLEAR cs_change.
    IF mi_exit IS BOUND.
      mi_exit->before_post( EXPORTING is_context = is_context
                            CHANGING  cs_change  = cs_change ).
    ENDIF.

  ENDMETHOD.

  METHOD after_post.

    CLEAR cs_change.
    IF mi_exit IS BOUND.
      mi_exit->after_post( EXPORTING is_context = is_context
                                     is_result  = is_result
                           CHANGING  cs_change  = cs_change ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
