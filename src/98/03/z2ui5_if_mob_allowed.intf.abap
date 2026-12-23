"! Which processes the user may work with, in one call. A host that reads
"! its authorizations from a table implements this next to
"! z2ui5_if_mob_host: the menu then asks once instead of once per process
"! (z2ui5_if_mob_host->is_allowed, which the app still asks before it starts
"! a process).
INTERFACE z2ui5_if_mob_allowed
  PUBLIC.

  "! The processes of the list the user may work with.
  "! @parameter it_process | the ids of the processes of the menu
  "! @parameter result     | those of them the user may work with
  METHODS get_allowed
    IMPORTING
      it_process    TYPE string_table
    RETURNING
      VALUE(result) TYPE string_table.

ENDINTERFACE.
