"! A host per area: an application whose areas reach different systems or
"! setups - a warehouse of EWM, one of LE-WM, a plant - implements this next
"! to z2ui5_if_mob_host and z2ui5_if_mob_areas on the host of the session.
"! While an area is open, the app asks the host of that area for everything
"! (processes, resource, lookup, settings, authorization, log, inbox, the
"! warehouse it proposes); on the tiles it asks the host of the session.
"!
"! The host of the session then names in get_processes the processes of
"! every area: the tiles show an area that has one, and the start parameter
"! process finds its area there.
INTERFACE z2ui5_if_mob_area_host
  PUBLIC.

  "! The host that serves an area. Asked anew in every roundtrip and never
  "! kept by the app.
  "! @parameter iv_area | the id of the area (z2ui5_if_mob_types=>ty_s_area-id)
  "! @parameter result  | not bound: the host of the session serves the area
  METHODS get_area_host
    IMPORTING
      iv_area       TYPE clike
    RETURNING
      VALUE(result) TYPE REF TO z2ui5_if_mob_host.

ENDINTERFACE.
