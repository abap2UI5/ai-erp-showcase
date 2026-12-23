"! What a warehouse has set up for a warehouse process type: the rows of the
"! verification profile that hold for every piece of work of that process
"! type, whatever process does it. The process type is known only once the
"! work is fetched (the warehouse task names it), so these rows come on top
"! of the profile of the process (z2ui5_if_mob_settings->get_profile).
"!
"! A host whose settings know process types implements this interface beside
"! z2ui5_if_mob_settings; z2ui5_cl_mob_profile asks for it. Settings
"! without it keep the profile per process. No method raises.
INTERFACE z2ui5_if_mob_settings_pt
  PUBLIC.

  "! What the warehouse changed in the verification profile of a warehouse
  "! process type.
  "! @parameter iv_warehouse    | the warehouse number
  "! @parameter iv_process_type | the warehouse process type of the work
  "! @parameter result          | only the rows set up, as get_profile( ) of
  "!                              z2ui5_if_mob_settings - empty: nothing
  "!                              set up for the process type
  METHODS get_profile_by_type
    IMPORTING
      iv_warehouse    TYPE clike
      iv_process_type TYPE clike
    RETURNING
      VALUE(result)   TYPE z2ui5_if_mob_types=>ty_s_profile.

ENDINTERFACE.
