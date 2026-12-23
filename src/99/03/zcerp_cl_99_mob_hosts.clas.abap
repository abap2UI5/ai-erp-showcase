"! <p class="shorttext synchronized" lang="en">Mobile framework - which host a session gets</p>
"!
"! Decides which host a session of the app gets: the host of every module
"! (zcerp_cl_99_mob_host), with a tile per module that brings a host, and
"! the host of the module whose tile is open.
"!
"! The start parameter <em>source=demo</em> does not change the host. It asks
"! for the sample data, and those are the mock of business-api
"! (zcerp_cl_99_app_source): the app switches business-api before it asks
"! here, and the host of the module then reaches the sample warehouse with
"! the same processes, resource and lookup it reaches a system with.
"!
"! The framework knows no module: the hosts live in the packages of the
"! modules (cloud-ewm: src/01/02) and are created by their names. So the
"! framework activates without any of them, and a session that asks for a
"! host the system does not have gets the empty host
"! (z2ui5_cl_mob_host_none), which says so.
CLASS zcerp_cl_99_mob_hosts DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " the modules that bring a host - each is an area of the start screen,
    " the area of its processes (z2ui5_if_mob_process~describe-area)
    CONSTANTS:
      BEGIN OF cs_module,
        ewm TYPE string VALUE `EWM`,
        wm  TYPE string VALUE `WM`,
        sd  TYPE string VALUE `SD`,
        pp  TYPE string VALUE `PP`,
        mm  TYPE string VALUE `MM`,
        pm  TYPE string VALUE `PM`,
      END OF cs_module.

    "! The host of a session of the scanner app: the host of every module
    "! (zcerp_cl_99_mob_host), a tile per module.
    CLASS-METHODS root
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_host.

    "! The host of one module alone, without tiles.
    "! @parameter iv_module | cs_module - initial: EWM
    "! @parameter result    | always bound - the empty host when the module
    "!                        has no host here
    CLASS-METHODS get
      IMPORTING
        iv_module     TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_host.

    "! The host of a module.
    "! @parameter iv_module | cs_module
    "! @parameter result    | not bound when the module has no host here
    CLASS-METHODS host_of
      IMPORTING
        iv_module     TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_host.

    "! The class of the host of a module, by the naming of the modules:
    "! ZCERP_CL_&lt;module&gt;_MOB_HOST.
    CLASS-METHODS class_of
      IMPORTING
        iv_module     TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    CLASS-METHODS create
      IMPORTING
        iv_class      TYPE string
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_host.

ENDCLASS.


CLASS zcerp_cl_99_mob_hosts IMPLEMENTATION.

  METHOD get.

    DATA(lv_module) = condense( CONV string( iv_module ) ).
    result = host_of( COND string( WHEN lv_module IS INITIAL THEN cs_module-ewm ELSE lv_module ) ).

    IF result IS NOT BOUND.
      result = NEW z2ui5_cl_mob_host_none( ).
    ENDIF.

  ENDMETHOD.

  METHOD root.

    result = NEW zcerp_cl_99_mob_host( ).

  ENDMETHOD.

  METHOD host_of.

    DATA(lv_module) = condense( CONV string( iv_module ) ).
    IF lv_module IS INITIAL.
      RETURN.
    ENDIF.
    result = create( class_of( lv_module ) ).

  ENDMETHOD.

  METHOD create.

    DATA lo_object TYPE REF TO object.

    TRY.
        CREATE OBJECT lo_object TYPE (iv_class).
        result ?= lo_object.
      CATCH cx_sy_create_object_error cx_sy_move_cast_error.
        " not installed, or no host
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD class_of.

    result = |ZCERP_CL_{ to_upper( condense( CONV string( iv_module ) ) ) }_MOB_HOST|.

  ENDMETHOD.

ENDCLASS.
