"! The customer exit of the mobile framework - no BAdI. A customer
"! implements this interface in ONE class of an own package; z2ui5_cl_mob_exit
"! finds the class by the interface, creates it once and calls it. More
"! than one implementing class is an error.
"!
"! Every method gets the work context read-only and one small structure it
"! may change. The structure arrives with the defaults of the framework;
"! what the method leaves alone stays as it is. Warehouse and process are
"! in the context - the class decides itself what it applies to.
INTERFACE z2ui5_if_mob_exit
  PUBLIC.

  "! Called before the menu is built, on every roundtrip. The place for a
  "! process of one's own: add it to ct_process, or remove one the
  "! warehouse does not use.
  "! @parameter iv_warehouse | the warehouse number - initial before the
  "!                           worker entered one
  "! @parameter ct_process   | the processes the application names
  METHODS processes
    IMPORTING
      iv_warehouse TYPE string
    CHANGING
      ct_process   TYPE z2ui5_cl_mob_registry=>ty_t_process.

  "! Called after a scan the flow accepted, before the context is kept.
  "! @parameter is_context | the context as it would be after the scan
  "! @parameter it_token   | the token candidates of the scan
  "! @parameter cs_change  | reject: refuse the scan, the context stays as
  "!                         it was; message: text for the worker
  METHODS after_scan
    IMPORTING
      is_context TYPE z2ui5_if_mob_types=>ty_s_context
      it_token   TYPE z2ui5_if_mob_types=>ty_t_token
    CHANGING
      cs_change  TYPE z2ui5_if_mob_types=>ty_s_exit_scan.

  "! Called before the posting service of a process posts.
  "! @parameter is_context | the finished work
  "! @parameter cs_change  | cancel: do not post; message: why
  METHODS before_post
    IMPORTING
      is_context TYPE z2ui5_if_mob_types=>ty_s_context
    CHANGING
      cs_change  TYPE z2ui5_if_mob_types=>ty_s_exit_before_post.

  "! Called after the posting service of a process posted, whether it
  "! succeeded or not. Nothing here can undo the posting.
  "! @parameter is_context | the work that was posted
  "! @parameter is_result  | what the posting reported
  "! @parameter cs_change  | message: an additional text for the worker
  METHODS after_post
    IMPORTING
      is_context TYPE z2ui5_if_mob_types=>ty_s_context
      is_result  TYPE z2ui5_if_mob_types=>ty_s_post_result
    CHANGING
      cs_change  TYPE z2ui5_if_mob_types=>ty_s_exit_after_post.

ENDINTERFACE.
