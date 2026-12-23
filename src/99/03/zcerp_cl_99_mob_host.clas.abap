"! <p class="shorttext synchronized" lang="en">Mobile framework - the host of every module</p>
"!
"! The host a session of the scanner app gets (zcerp_cl_99_mob_hosts=>root):
"! a tile per module that brings a host (z2ui5_if_mob_areas), and the host
"! of that module serves the area once it is open
"! (z2ui5_if_mob_area_host) - its menu, its warehouse, its resource, its
"! settings and its processes. The processes name their module as their
"! area (z2ui5_if_mob_process~describe-area).
"!
"! The warehouse belongs to the area: EWM and WM ask for their warehouse
"! number, shipping for its transport planning point, maintenance for its
"! plant; production and inventory need none. This host proposes none -
"! the host of the area does.
"!
"! While no area is open, what the app asks of a host (device profile,
"! label) is answered by the host of EWM, else by the first module there
"! is. A module that is not installed has no tile. It keeps no state.
CLASS zcerp_cl_99_mob_host DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_host.
    INTERFACES z2ui5_if_mob_areas.
    INTERFACES z2ui5_if_mob_area_host.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_module,
        s_area TYPE z2ui5_if_mob_types=>ty_s_area,
        host   TYPE REF TO z2ui5_if_mob_host,
      END OF ty_s_module.
    TYPES ty_t_module TYPE STANDARD TABLE OF ty_s_module WITH EMPTY KEY.

    "! the modules installed here, with their hosts, in the order of the tiles
    METHODS modules
      RETURNING
        VALUE(result) TYPE ty_t_module.

    "! the host while no area is open: EWM, else the first module there is
    METHODS first
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_host.

ENDCLASS.


CLASS zcerp_cl_99_mob_host IMPLEMENTATION.

  METHOD modules.

    DATA(lt_area) = VALUE z2ui5_if_mob_types=>ty_t_area(
        ( id              = zcerp_cl_99_mob_hosts=>cs_module-ewm
          title           = `Warehouse (EWM)`
          info            = `Tasks, handling units, shipping`
          icon            = `sap-icon://shipping-status`
          needs_warehouse = abap_true
          sort            = 10 )
        ( id              = zcerp_cl_99_mob_hosts=>cs_module-wm
          title           = `Warehouse (WM)`
          info            = `Transfer orders, storage units`
          icon            = `sap-icon://inventory`
          needs_warehouse = abap_true
          sort            = 20 )
        ( id              = zcerp_cl_99_mob_hosts=>cs_module-sd
          title           = `Shipping`
          info            = `Load shipments`
          icon            = `sap-icon://sales-order`
          needs_warehouse = abap_true
          sort            = 30 )
        ( id              = zcerp_cl_99_mob_hosts=>cs_module-pp
          title           = `Production`
          info            = `Confirm handling units`
          icon            = `sap-icon://factory`
          sort            = 40 )
        ( id              = zcerp_cl_99_mob_hosts=>cs_module-mm
          title           = `Inventory`
          info            = `Transfer between storage locations`
          icon            = `sap-icon://cart`
          sort            = 50 )
        ( id              = zcerp_cl_99_mob_hosts=>cs_module-pm
          title           = `Maintenance`
          info            = `Measurements`
          icon            = `sap-icon://wrench`
          needs_warehouse = abap_true
          sort            = 60 ) ).

    LOOP AT lt_area INTO DATA(ls_area).
      DATA(lo_host) = zcerp_cl_99_mob_hosts=>host_of( ls_area-id ).
      IF lo_host IS NOT BOUND.
        " the module is not installed here
        CONTINUE.
      ENDIF.
      " what there is to scan: the menu of the area shows it
      ls_area-t_hint = lo_host->get_hints( ).
      INSERT VALUE #( s_area = ls_area
                      host   = lo_host ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD first.

    result = zcerp_cl_99_mob_hosts=>host_of( zcerp_cl_99_mob_hosts=>cs_module-ewm ).
    IF result IS BOUND.
      RETURN.
    ENDIF.
    DATA(lt_module) = modules( ).
    result = COND #( WHEN lt_module IS NOT INITIAL
                     THEN lt_module[ 1 ]-host
                     ELSE NEW z2ui5_cl_mob_host_none( ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_areas~get_areas.

    result = VALUE #( FOR ls_module IN modules( ) ( ls_module-s_area ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_area_host~get_area_host.

    " unbound for an area of no module: the app stays with this host
    result = zcerp_cl_99_mob_hosts=>host_of( iv_area ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_processes.

    " the tiles: the processes of every module
    LOOP AT modules( ) INTO DATA(ls_module).
      INSERT LINES OF ls_module-host->get_processes( ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~is_allowed.

    " the module of the process decides - while an area is open the app asks
    " its host itself
    DATA(lv_process) = to_upper( condense( CONV string( iv_process ) ) ).
    LOOP AT modules( ) INTO DATA(ls_module).
      LOOP AT ls_module-host->get_processes( ) INTO DATA(lo_process).
        IF to_upper( lo_process->describe( )-id ) = lv_process.
          result = ls_module-host->is_allowed( lv_process ).
          RETURN.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
    result = abap_false.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_warehouse.

    " the host of the area proposes its own
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_resource.

    result = first( )->get_resource( ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_lookup.

    result = first( )->get_lookup( ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_label.

    result = first( )->get_label( ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_hints.

    " every area says what there is to scan in it (get_areas)
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_settings.

    result = first( )->get_settings( ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_log_object.

    result = first( )->get_log_object( ).

  ENDMETHOD.

ENDCLASS.
