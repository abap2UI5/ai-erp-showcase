"! <p class="shorttext synchronized" lang="en">Warehouse monitor - maintained master data</p>
"!
"! A data source in front of another one: it passes everything through and
"! lays what was maintained in the monitor on top of it -
"!
"! <ul><li>per lane whether it is inactive or locked, when it was counted
"! last, a remark, the material it is meant for and - where the bin does not
"! say it right - its width, its depth and the side it fills up towards
"! (table ZCERP_EWM_LANE)</li>
"! <li>per material how many pallets go on top of each other and its
"! replenishment lead time (table ZCERP_EWM_MAT)</li></ul>
"!
"! So the source underneath - the warehouse system, or the mock of business-api -
"! does not have to know these things, and what the people on the floor
"! maintain survives a change of the source. The two tables are read and
"! written through business-api (zabaputil_if_bus_ca_table); its mock starts
"! without anything maintained.
CLASS zcerp_cl_ewm_whm_source_master DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_whm_source.

    TYPES ty_t_lane TYPE STANDARD TABLE OF zcerp_ewm_lane WITH EMPTY KEY.
    TYPES ty_t_material TYPE STANDARD TABLE OF zcerp_ewm_mat WITH EMPTY KEY.

    "! @parameter source    | where everything else comes from
    "! @parameter from_db   | read what was maintained from the two tables
    "! @parameter lanes     | with from_db off: the maintained lanes
    "! @parameter materials | with from_db off: the maintained materials
    METHODS constructor
      IMPORTING
        source    TYPE REF TO zcerp_if_ewm_whm_source
        from_db   TYPE abap_bool DEFAULT abap_true
        lanes     TYPE ty_t_lane OPTIONAL
        materials TYPE ty_t_material OPTIONAL.

    "! Keep what was maintained for a lane: inactive, locked, last_count,
    "! remark and target of the structure, under its lane number. A width, a
    "! depth and a direction maintained before stay as they were.
    CLASS-METHODS lane_save
      IMPORTING
        lane TYPE zcerp_if_ewm_whm_source=>ty_s_lane.

    "! Keep the stack height and the replenishment lead time of a material;
    "! 0 forgets the one, and the monitor works it out again or takes its
    "! default.
    CLASS-METHODS material_save
      IMPORTING
        material  TYPE string
        stack     TYPE i
        lead_days TYPE i DEFAULT 0.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_source   TYPE REF TO zcerp_if_ewm_whm_source.
    DATA mt_lane     TYPE ty_t_lane.
    DATA mt_material TYPE ty_t_material.

    CONSTANTS:
      "! The tables of the lanes and the materials
      BEGIN OF cs_table,
        lane     TYPE string VALUE `ZCERP_EWM_LANE`,
        material TYPE string VALUE `ZCERP_EWM_MAT`,
      END OF cs_table.

    "! The mock of the tables starts without anything maintained
    CLASS-METHODS sample_register.

ENDCLASS.


CLASS zcerp_cl_ewm_whm_source_master IMPLEMENTATION.

  METHOD constructor.

    mo_source = source.

    IF from_db = abap_false.
      mt_lane     = lanes.
      mt_material = materials.
      RETURN.
    ENDIF.

    " nothing maintained yet is no error
    sample_register( ).
    DATA(li_table) = zabaputil_cl_bus_factory=>ca_table( ).
    li_table->read( EXPORTING iv_table = cs_table-lane
                    IMPORTING et_data  = mt_lane ).
    li_table->read( EXPORTING iv_table = cs_table-material
                    IMPORTING et_data  = mt_material ).
    SORT mt_lane BY lane.
    SORT mt_material BY material.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_areas.

    " a lane of another size or direction changes the outline of its area
    LOOP AT mt_lane TRANSPORTING NO FIELDS WHERE width > 0 OR depth > 0 OR dir IS NOT INITIAL.
      result = zcerp_cl_ewm_whm_live_source=>areas_of( zcerp_if_ewm_whm_source~read_lanes( ) ).
      RETURN.
    ENDLOOP.
    result = mo_source->read_areas( ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_lanes.

    result = mo_source->read_lanes( ).

    LOOP AT result ASSIGNING FIELD-SYMBOL(<lane>).

      DATA(ls_kept) = VALUE #( mt_lane[ lane = <lane>-lane ] OPTIONAL ).
      IF ls_kept IS INITIAL.
        CONTINUE.
      ENDIF.

      " a lane that was maintained is maintained as a whole
      <lane>-inactive   = ls_kept-inactive.
      <lane>-locked     = ls_kept-locked.
      <lane>-last_count = ls_kept-last_count.
      <lane>-remark     = ls_kept-remark.
      <lane>-target     = ls_kept-target.

      " the size and the direction where the bin does not say them right:
      " the width across the lane, the depth along it
      IF ls_kept-width <= 0 AND ls_kept-depth <= 0 AND ls_kept-dir IS INITIAL.
        CONTINUE.
      ENDIF.
      DATA(lv_along) = xsdbool( <lane>-dir = `left` OR <lane>-dir = `right` ).
      DATA(lv_width) = COND zcerp_if_ewm_whm_source=>ty_number( WHEN ls_kept-width > 0 THEN ls_kept-width
                                                                WHEN lv_along = abap_true THEN <lane>-height
                                                                ELSE <lane>-width ).
      DATA(lv_depth) = COND zcerp_if_ewm_whm_source=>ty_number( WHEN ls_kept-depth > 0 THEN ls_kept-depth
                                                                WHEN lv_along = abap_true THEN <lane>-width
                                                                ELSE <lane>-height ).
      IF ls_kept-dir IS NOT INITIAL.
        <lane>-dir = condense( ls_kept-dir ).
      ENDIF.
      IF <lane>-dir = `left` OR <lane>-dir = `right`.
        <lane>-width  = lv_depth.
        <lane>-height = lv_width.
      ELSE.
        <lane>-width  = lv_width.
        <lane>-height = lv_depth.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_materials.

    result = mo_source->read_materials( ).

    LOOP AT result ASSIGNING FIELD-SYMBOL(<material>).

      DATA(ls_kept) = VALUE #( mt_material[ material = <material>-material ] OPTIONAL ).
      IF ls_kept-stack > 0.
        <material>-stack = ls_kept-stack.
      ENDIF.
      IF ls_kept-lead_days > 0.
        <material>-lead_days = ls_kept-lead_days.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_stock.

    result = mo_source->read_stock( ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_plan.

    result = mo_source->read_plan( ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_currency.

    result = mo_source->read_currency( ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_gates.

    result = mo_source->read_gates( ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_activity.

    result = mo_source->read_activity( ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_history.

    result = mo_source->read_history( ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_cost_rate.

    result = mo_source->read_cost_rate( ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_demand.

    result = mo_source->read_demand( ).

  ENDMETHOD.

  METHOD lane_save.

    DATA lt_lane TYPE ty_t_lane.

    " the size and the direction are maintained in the table itself
    sample_register( ).
    DATA(li_table) = zabaputil_cl_bus_factory=>ca_table( ).
    li_table->read( EXPORTING iv_table    = cs_table-lane
                              it_selopt   = VALUE #( ( name    = `LANE`
                                                       t_range = VALUE #( ( sign = 'I' option = 'EQ' low = lane-lane ) ) ) )
                              iv_max_rows = 1
                    IMPORTING et_data     = lt_lane ).
    DATA(ls_geometry) = VALUE #( lt_lane[ 1 ] OPTIONAL ).

    DATA(ls_kept) = VALUE zcerp_ewm_lane( lane       = lane-lane
                                         inactive   = lane-inactive
                                         locked     = lane-locked
                                         last_count = lane-last_count
                                         remark     = lane-remark
                                         target     = lane-target
                                         width      = ls_geometry-width
                                         depth      = ls_geometry-depth
                                         dir        = ls_geometry-dir ).

    li_table->modify( iv_table  = cs_table-lane
                      it_data   = VALUE ty_t_lane( ( ls_kept ) )
                      iv_commit = abap_true ).

  ENDMETHOD.

  METHOD material_save.

    sample_register( ).
    DATA(li_table) = zabaputil_cl_bus_factory=>ca_table( ).
    IF stack > 0 OR lead_days > 0.
      li_table->modify( iv_table  = cs_table-material
                        it_data   = VALUE ty_t_material( ( material  = material
                                                           stack     = nmax( val1 = stack
                                                                             val2 = 0 )
                                                           lead_days = nmax( val1 = lead_days
                                                                             val2 = 0 ) ) )
                        iv_commit = abap_true ).
    ELSE.
      " nothing to delete is no error: nothing was maintained
      li_table->delete( iv_table  = cs_table-material
                        it_data   = VALUE ty_t_material( ( material = material ) )
                        iv_commit = abap_true ).
    ENDIF.

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_set( iv_table = cs_table-lane
                                             it_key   = VALUE #( ( `LANE` ) )
                                             it_data  = VALUE ty_t_lane( ) ).
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = cs_table-material
                                             it_key   = VALUE #( ( `MATERIAL` ) )
                                             it_data  = VALUE ty_t_material( ) ).

  ENDMETHOD.

ENDCLASS.
