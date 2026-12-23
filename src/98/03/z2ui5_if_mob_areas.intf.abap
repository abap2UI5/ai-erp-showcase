"! The areas of the start screen - a tile each: warehouse, production,
"! inventory ... A host that offers processes of several areas implements
"! this next to z2ui5_if_mob_host; the app asks a host that does. A process
"! names its area in describe( ) (z2ui5_if_mob_types=>ty_s_process_info-area).
"!
"! A host that does not implement it has no tiles: the start screen asks
"! for the warehouse number and shows every process, as it always did.
INTERFACE z2ui5_if_mob_areas
  PUBLIC.

  "! The areas the application offers. Only an area that needs a warehouse
  "! asks for its number (ty_s_area-needs_warehouse).
  "! @parameter result | an area without a process gets no tile; empty: no
  "!                     tiles at all
  METHODS get_areas
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_area.

ENDINTERFACE.
