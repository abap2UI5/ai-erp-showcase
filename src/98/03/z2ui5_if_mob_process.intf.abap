"! A warehouse process: the steps it consists of, where its work comes from
"! and how the finished work is posted. Implemented once per process; the
"! implementation is the only place of a process that calls the system.
INTERFACE z2ui5_if_mob_process
  PUBLIC.

  TYPES ty_t_step TYPE STANDARD TABLE OF REF TO z2ui5_if_mob_step WITH EMPTY KEY.

  "! What the process is: id, title, kind, whether it needs a resource and
  "! its default verification profile. No backend call.
  "! @parameter result | id never initial
  METHODS describe
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_process_info.

  "! The steps in the order they are worked through. The same steps in the
  "! same order on every call - which of them a piece of work needs is
  "! decided by z2ui5_if_mob_step~is_needed and the verification profile.
  METHODS get_steps
    RETURNING
      VALUE(result) TYPE ty_t_step.

  "! Fetches the next piece of work and writes its keys (warehouse order,
  "! warehouse task) into the context. Progress, collected values and the
  "! attempt id are not its business - z2ui5_cl_mob_flow->start resets them.
  "! @parameter cs_context | warehouse and resource are given
  "! @raising z2ui5_cx_mob_error | no work, or the backend refused
  METHODS fetch_work
    CHANGING
      cs_context TYPE z2ui5_if_mob_types=>ty_s_context
    RAISING
      z2ui5_cx_mob_error.

  "! Posts the work of the context: lock, post in the system, one
  "! COMMIT. Safe to call again with the same attempt id - a piece of work
  "! that is already posted is not posted twice.
  "! @parameter is_context | every needed step is done
  "! @parameter result     | the messages of the backend, for the worker
  "! @raising z2ui5_cx_mob_error | the posting could not be attempted at all
  METHODS post
    IMPORTING
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_post_result
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
