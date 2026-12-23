"! <p class="shorttext synchronized" lang="en">Mobile EWM - the app for every process</p>
"!
"! Start with <em>?app_start=zcerp_cl_99_mob_app</em>. The mock is always active.
"! The start screen has a tile per
"! module (EWM, WM, SD, PP, MM, PM); <em>&amp;area=WM</em> opens one at once,
"! <em>&amp;process=&lt;id&gt;</em> one process, <em>&amp;lgnum=0001</em> the warehouse.
"! The start page lists the app once per area or process it starts with
"! (zcerp_cl_99_app_catalog, ty_s_app-start; factory).
"!
"! The scanner app of this repository: the app of mobile-sdk
"! (z2ui5_cl_mob_app) - its screens, its device and its processes - with
"! what is of this repository:
"! <ul>
"! <li>the host of every module, each area served by the host of its module
"! (zcerp_cl_99_mob_hosts, zcerp_cl_99_mob_host)</li>
"! <li>The entry selects the mock before resolving any host
"! (zcerp_cl_99_app_source, as the common entry zcerp_cl_99_app does for every app).</li>
"! <li>the prefix the browser keeps the name of the device under</li>
"! </ul>
"!
"! Nothing of it has run on an ABAP system.
CLASS zcerp_cl_99_mob_app DEFINITION
  PUBLIC
  INHERITING FROM z2ui5_cl_mob_app
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! @parameter iv_warehouse | the warehouse number to start with - not
    "!                           supplied: the start parameter lgnum, then
    "!                           what the host proposes
    "! @parameter iv_area      | the module whose tile is opened at once
    "!                           (zcerp_cl_99_mob_hosts=>cs_module) - not
    "!                           supplied: the start parameter area, then the
    "!                           tiles
    "! @parameter iv_process   | the id of the process to open at once, when the
    "!                           warehouse is known - not supplied: the start
    "!                           parameter process, then the menu
    METHODS constructor
      IMPORTING
        iv_warehouse TYPE clike OPTIONAL
        iv_area      TYPE clike OPTIONAL
        iv_process   TYPE clike OPTIONAL.

    "! The app as an entry of the start page opens it.
    "! @parameter iv_start | the start parameters as in the address:
    "!                       area=WM&amp;process=WM_TO_CONFIRM - area, process,
    "!                       and lgnum are taken, others ignored
    CLASS-METHODS factory
      IMPORTING
        iv_start      TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_99_mob_app.

  PROTECTED SECTION.
    DATA launch_params TYPE string.
    METHODS view_header REDEFINITION.
    METHODS view_body REDEFINITION.
    METHODS roundtrip_begin REDEFINITION.
    METHODS is_sample REDEFINITION.
    METHODS host_create REDEFINITION.
    METHODS storage_prefix REDEFINITION.

ENDCLASS.


CLASS zcerp_cl_99_mob_app IMPLEMENTATION.

  METHOD view_header.
    DATA(nav) = zcerp_cl_99_showcase=>toolbar( page = page title = caption icon = `sap-icon://bar-code` back = back ).
    view_device_header( nav ).
  ENDMETHOD.

  METHOD view_body.
    DATA(params) = |area={ mv_area }|.
    IF mv_screen = c_screen-process AND mv_area = `WM`.
      params = |{ params }&process={ mv_process_id }|.
    ELSEIF mv_screen = c_screen-menu AND launch_params = `area=EWM&source=demo`.
      params = launch_params.
    ELSEIF mv_screen = c_screen-process AND mv_area = `EWM`.
      CLEAR params.
    ENDIF.
    result = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_99_MOB_APP`
        handheld = abap_true start = params ).
    IF mv_screen = c_screen-process AND t_hint IS NOT INITIAL.
      DATA(help) = result->ele( `Panel` )->a( n = `headerText` v = `Sample scans` )->a( n = `expandable` v = `true`
          )->a( n = `expanded` v = `false` )->a( n = `class` v = `sapUiTinyMarginBottom` ).
      LOOP AT t_hint INTO DATA(line).
        help->tag( `Text` )->a( n = `text` v = line-text )->a( n = `class` v = `sapUiTinyMarginBottom` ).
      ENDLOOP.
    ENDIF.
  ENDMETHOD.

  METHOD constructor.

    super->constructor( iv_warehouse = iv_warehouse
                        iv_area      = iv_area
                        iv_process   = iv_process ).

  ENDMETHOD.

  METHOD factory.

    DATA lv_warehouse TYPE string.
    DATA lv_area      TYPE string.
    DATA lv_process   TYPE string.

    SPLIT iv_start AT `&` INTO TABLE DATA(lt_part).
    LOOP AT lt_part INTO DATA(lv_part).
      SPLIT lv_part AT `=` INTO DATA(lv_name) DATA(lv_value).
      CASE to_lower( condense( lv_name ) ).
        WHEN `lgnum`.
          lv_warehouse = lv_value.
        WHEN `area`.
          lv_area = lv_value.
        WHEN `process`.
          lv_process = lv_value.
      ENDCASE.
    ENDLOOP.

    result = NEW #( iv_warehouse = lv_warehouse
                    iv_area      = lv_area
                    iv_process   = lv_process ).
    result->launch_params = iv_start.

  ENDMETHOD.

  METHOD roundtrip_begin.

    IF client IS BOUND.
      handled = zcerp_cl_99_showcase=>prepare_journey( client ).
    ENDIF.
    z2ui5_cl_mob_exit=>set_instance( ).
    IF iv_first = abap_true.
      zcerp_cl_99_app_source=>join_shift( ).
    ENDIF.

  ENDMETHOD.

  METHOD is_sample.

    result = abap_true.

  ENDMETHOD.

  METHOD host_create.

    " the host of every module - an area is opened by the start parameter
    " area, not by another host
    result = zcerp_cl_99_mob_hosts=>root( ).

  ENDMETHOD.

  METHOD storage_prefix.

    result = `zcerp_mob`.

  ENDMETHOD.

ENDCLASS.
