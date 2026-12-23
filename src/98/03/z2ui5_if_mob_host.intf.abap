"! Where the app's warehouse comes from: the processes of the menu, the
"! resource of the worker and the lookup that says what a scanned value is.
"! The app knows this interface only and keeps one host for the session.
"!
"! Every application brings its host and gives it to the app
"! (z2ui5_cl_mob_app->host_create). A host on sample data says so in its
"! label, its warehouse and its hints.
"!
"! The app holds its host between roundtrips, so a host is serializable.
"! The objects it hands out (processes, resource, lookup) are asked for
"! anew on every roundtrip and never kept by the app.
INTERFACE z2ui5_if_mob_host
  PUBLIC.

  INTERFACES if_serializable_object.

  "! The processes the menu offers - the host names them, nothing is looked
  "! up. The customer exit may add some (z2ui5_if_mob_exit->processes).
  "! @parameter result | empty: no process at all
  METHODS get_processes
    RETURNING
      VALUE(result) TYPE z2ui5_cl_mob_registry=>ty_t_process.

  "! The resource of the worker.
  "! @parameter result | not bound: the warehouse works without resources -
  "!                     the app hides the logon, and none of its processes
  "!                     may need a resource
  METHODS get_resource
    RETURNING
      VALUE(result) TYPE REF TO z2ui5_if_mob_resource.

  "! What says whether a scanned value is a bin, a handling unit or a
  "! product.
  "! @parameter result | always bound
  METHODS get_lookup
    RETURNING
      VALUE(result) TYPE REF TO z2ui5_if_mob_lookup.

  "! What the start screen says about where the data comes from.
  "! @parameter result | initial: a system - nothing to say; the sample
  "!                     data say that they are
  METHODS get_label
    RETURNING
      VALUE(result) TYPE string.

  "! The warehouse number to start with when the start address names none.
  "! @parameter result | initial: the worker enters it; the sample data
  "!                     propose their warehouse
  METHODS get_warehouse
    RETURNING
      VALUE(result) TYPE string.

  "! What there is to scan - for the sample data, whose warehouse has no
  "! labels a worker could hold a scanner to. Shown where no area is
  "! open; an area the host names (z2ui5_if_mob_areas) shows its own
  "! hints (z2ui5_if_mob_types=>ty_s_area-t_hint) and not these.
  "! @parameter result | one line per kind of thing; empty: nothing to say
  METHODS get_hints
    RETURNING
      VALUE(result) TYPE string_table.

  "! What the warehouses of this host have set up.
  "! @parameter result | always bound
  METHODS get_settings
    RETURNING
      VALUE(result) TYPE REF TO z2ui5_if_mob_settings.

  "! Whether the user may work with a process. The menu shows a process the
  "! user may not work with as inactive, and the app refuses to start it.
  "! @parameter iv_process | the id of the process
  METHODS is_allowed
    IMPORTING
      iv_process    TYPE clike
    RETURNING
      VALUE(result) TYPE abap_bool.

  "! The object of the application log the postings are written to
  "! (z2ui5_cl_mob_post_log), one log per posting.
  "! @parameter result | initial: nothing is logged
  METHODS get_log_object
    RETURNING
      VALUE(result) TYPE string.

ENDINTERFACE.
