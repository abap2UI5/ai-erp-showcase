"! <p class="shorttext synchronized" lang="en">Warehouse monitor - the plan and its texts</p>
"!
"! What the monitor, the wall screen and the forklift screen have in common:
"! the lanes as items of the FloorPlan control, coloured by what was asked
"! for, the text that says what the colours mean, and the German number and
"! date formats.
"!
"! Every colour of the plan is decided here, in <em>state_of</em>.
CLASS zcerp_cl_ewm_whm_plan DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS:
      "! What the plan is coloured by
      BEGIN OF cs_mode,
        fill     TYPE string VALUE `FILL`,
        old      TYPE string VALUE `OLD`,
        abc      TYPE string VALUE `ABC`,
        compress TYPE string VALUE `COMPRESS`,
        count    TYPE string VALUE `COUNT`,
        "! whether the material belongs where it lies
        zone     TYPE string VALUE `ZONE`,
        "! how busy the lane was
        moves    TYPE string VALUE `MOVES`,
        "! old packages behind young ones
        fifo     TYPE string VALUE `FIFO`,
        "! warehouse tasks not confirmed yet - a red frame around the lane
        tasks    TYPE string VALUE `TASKS`,
      END OF cs_mode.

    "! The lanes as items of the plan.
    "!
    "! @parameter lanes   | the lanes with their figures
    "! @parameter mode    | a value of cs_mode
    "! @parameter advice  | needed for the modes zone, moves and fifo
    "! @parameter in_past | show what lay in the lanes on another day -
    "!                      the fill level then, whatever the mode
    "! @parameter past    | with in_past: the stock of that day
    "! @parameter flagged | lanes with an open task; they get a flag
    CLASS-METHODS items
      IMPORTING
        lanes         TYPE zcerp_cl_ewm_whm_calc=>ty_t_lane
        mode          TYPE string
        advice        TYPE REF TO zcerp_cl_ewm_whm_advice OPTIONAL
        in_past       TYPE abap_bool DEFAULT abap_false
        past          TYPE zcerp_cl_ewm_whm_advice=>ty_t_past OPTIONAL
        flagged       TYPE string_table OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.

    "! The halls as outlines, and every gate as a small square with its name.
    CLASS-METHODS areas
      IMPORTING
        areas         TYPE zcerp_if_ewm_whm_source=>ty_t_area
        gates         TYPE zcerp_if_ewm_whm_source=>ty_t_gate OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.

    TYPES:
      "! what drives in the hall: the forklifts where they confirmed last,
      "! the open warehouse tasks as their ways from bin to bin
      BEGIN OF ty_s_traffic,
        markers TYPE z2ui5_cl_cci_floor_plan=>ty_t_marker,
        lines   TYPE z2ui5_cl_cci_floor_plan=>ty_t_line,
      END OF ty_s_traffic.

    "! The forklifts and the open tasks on the plan. A resource stands on the
    "! lane or the gate of its last task - one nobody is logged on to is
    "! drawn grey. A task between two places of the plan is drawn as the
    "! shortest way around the lanes (z2ui5_cl_cci_floor_route), the arrow at
    "! its end; one of the resource's own orders in its colour. The length of
    "! a way is written on it only while the plan shows a few
    "! (c_way_titles) - more would cover the names of the lanes; a forklift
    "! carries the metres of the ways of its own orders after its rate.
    "!
    "! @parameter items     | the lanes of the plan
    "! @parameter areas     | the areas and the gates of the plan
    "! @parameter resources | the resources of the warehouse
    "! @parameter tasks     | its open warehouse tasks
    "! @parameter orders    | its open warehouse orders - who has which
    "! @parameter all_ways  | abap_true: every way; abap_false: only the
    "!                        ways of <em>resource</em> - none without one,
    "!                        so that a full hall is no tangle of lines
    "! @parameter resource  | the forklift whose ways are drawn
    CLASS-METHODS traffic
      IMPORTING
        items         TYPE z2ui5_cl_cci_floor_plan=>ty_t_item
        areas         TYPE z2ui5_cl_cci_floor_plan=>ty_t_area
        resources     TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource
        tasks         TYPE zcerp_if_ewm_queue_source=>ty_t_task
        orders        TYPE zcerp_if_ewm_queue_source=>ty_t_order OPTIONAL
        all_ways      TYPE abap_bool DEFAULT abap_true
        resource      TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_traffic.

    TYPES:
      "! the plan as a hall in 3D (z2ui5_cl_cci_hall_3d)
      BEGIN OF ty_s_hall,
        boxes   TYPE z2ui5_cl_cci_hall_3d=>ty_t_box,
        doors   TYPE z2ui5_cl_cci_hall_3d=>ty_t_door,
        markers TYPE z2ui5_cl_cci_hall_3d=>ty_t_marker,
        routes  TYPE z2ui5_cl_cci_hall_3d=>ty_t_route,
        "! the size of the floor, as the control reads it
        width   TYPE string,
        depth   TYPE string,
      END OF ty_s_hall.

    "! The plan as a hall in 3D: every lane a box as high as a stack of
    "! pallets (c_stack_height), filled from the floor up in the colour of
    "! its state; every gate a door; every forklift a marker at its lane or
    "! gate; every way a route on the floor.
    "!
    "! @parameter items   | the lanes of the plan
    "! @parameter areas   | the halls and the gates of the plan
    "! @parameter traffic | the forklifts and their ways, if shown
    CLASS-METHODS hall_3d
      IMPORTING
        items         TYPE z2ui5_cl_cci_floor_plan=>ty_t_item
        areas         TYPE z2ui5_cl_cci_floor_plan=>ty_t_area
        traffic       TYPE ty_s_traffic OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_hall.

    "! the height of a lane in 3D, in metres: three pallets stacked
    CONSTANTS c_stack_height TYPE z2ui5_cl_cci_hall_3d=>ty_number VALUE '3.6'.
    "! the height of a gate in 3D, in metres
    CONSTANTS c_door_height TYPE z2ui5_cl_cci_hall_3d=>ty_number VALUE '4.5'.

    "! What the colours of a mode mean.
    CLASS-METHODS legend
      IMPORTING
        mode          TYPE string
        advice        TYPE REF TO zcerp_cl_ewm_whm_advice OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! The colour of a lane: a value of z2ui5_cl_cci_floor_plan=>cs_state.
    CLASS-METHODS state_of
      IMPORTING
        lane          TYPE zcerp_cl_ewm_whm_calc=>ty_s_lane
        mode          TYPE string
        advice        TYPE REF TO zcerp_cl_ewm_whm_advice OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! What is special about a lane, in words.
    CLASS-METHODS note_of
      IMPORTING
        lane          TYPE zcerp_cl_ewm_whm_calc=>ty_s_lane
      RETURNING
        VALUE(result) TYPE string.

    "! A number the German way: 12.659,5
    CLASS-METHODS number
      IMPORTING
        val           TYPE numeric
        decimals      TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS volume
      IMPORTING
        val           TYPE numeric
        decimals      TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE string.

    "! A share from 0 to 1 as 56 %
    CLASS-METHODS percent
      IMPORTING
        val           TYPE numeric
      RETURNING
        VALUE(result) TYPE string.

    "! A date as 27.11.2026; nothing for no date
    CLASS-METHODS date
      IMPORTING
        val           TYPE d
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! At most so many ways carry their length in metres
    CONSTANTS c_way_titles TYPE i VALUE 3.

ENDCLASS.


CLASS zcerp_cl_ewm_whm_plan IMPLEMENTATION.

  METHOD items.

    LOOP AT lanes INTO DATA(ls_lane).

      " a lane without a known size is drawn as a common one - it has no
      " capacity all the same, and the data quality check names it; one
      " that fills up sideways lies across
      IF ls_lane-width <= 0 OR ls_lane-height <= 0.
        DATA(lv_across) = xsdbool( ls_lane-dir = `left` OR ls_lane-dir = `right` ).
        ls_lane-width  = COND #( WHEN lv_across = abap_true THEN 12 ELSE 3 ).
        ls_lane-height = COND #( WHEN lv_across = abap_true THEN 3 ELSE 12 ).
      ENDIF.

      DATA(lv_gone) = xsdbool( ls_lane-inactive = abap_true OR ls_lane-taken_by IS NOT INITIAL ).
      DATA(lv_title) = COND string( WHEN line_exists( flagged[ table_line = ls_lane-lane ] )
                                    THEN |{ ls_lane-lane } ⚑|
                                    ELSE ls_lane-lane ).
      " open warehouse tasks: the forklift is on its way
      IF ls_lane-open_tasks > 0.
        lv_title = |{ lv_title } ⇄{ ls_lane-open_tasks }|.
      ENDIF.

      IF in_past = abap_true.

        " another day: the fill level of that day, measured against what
        " the lane holds with the material of today
        DATA(lv_then) = VALUE #( past[ lane = ls_lane-lane ]-quantity OPTIONAL ).
        DATA(lv_share) = COND zcerp_cl_ewm_whm_calc=>ty_number( WHEN ls_lane-capacity > 0 THEN lv_then / ls_lane-capacity ).

        INSERT VALUE #( key     = ls_lane-lane
                        x       = ls_lane-x
                        y       = ls_lane-y
                        width   = ls_lane-width
                        height  = ls_lane-height
                        fill    = nmin( val1 = lv_share
                                        val2 = 1 )
                        dir     = ls_lane-dir
                        state   = COND #( WHEN lv_gone = abap_true OR lv_then <= 0 THEN z2ui5_cl_cci_floor_plan=>cs_state-none
                                          WHEN lv_share > 1 THEN z2ui5_cl_cci_floor_plan=>cs_state-error
                                          WHEN lv_share <= zcerp_cl_ewm_whm_calc=>c_quick_win_fill THEN z2ui5_cl_cci_floor_plan=>cs_state-warning
                                          ELSE z2ui5_cl_cci_floor_plan=>cs_state-success )
                        blocked = lv_gone
                        title   = lv_title
                        text    = COND #( WHEN lv_then > 0 THEN volume( lv_then ) ELSE `empty` )
                        info    = COND #( WHEN lv_then > 0 THEN percent( lv_share ) ) )
               INTO TABLE result.
        CONTINUE.

      ENDIF.

      DATA(lv_fill) = COND string( WHEN lv_gone = abap_false THEN percent( ls_lane-fill ) ).

      INSERT VALUE #( key     = ls_lane-lane
                      x       = ls_lane-x
                      y       = ls_lane-y
                      width   = ls_lane-width
                      height  = ls_lane-height
                      " a lane above its capacity is drawn full, and red
                      fill    = nmin( val1 = ls_lane-fill
                                      val2 = 1 )
                      dir     = ls_lane-dir
                      state   = state_of( lane   = ls_lane
                                          mode   = mode
                                          advice = advice )
                      blocked = lv_gone
                      title   = lv_title
                      text    = COND #( WHEN ls_lane-inactive = abap_true    THEN `inactive`
                                        WHEN ls_lane-taken_by IS NOT INITIAL THEN |occupied by { ls_lane-taken_by }|
                                        WHEN ls_lane-hu_count = 0            THEN `empty`
                                        ELSE ls_lane-material_name )
                      info    = COND #( WHEN ls_lane-hu_count > 0
                                        THEN |{ lv_fill } - { ls_lane-hu_count } HU| ) )
             INTO TABLE result.

    ENDLOOP.

  ENDMETHOD.

  METHOD areas.

    result = VALUE #( FOR ls_area IN areas
                      ( key    = ls_area-area
                        title  = ls_area-title
                        x      = ls_area-x
                        y      = ls_area-y
                        width  = ls_area-width
                        height = ls_area-height ) ).

    " a gate is a box around its place, wide enough for its name
    LOOP AT gates INTO DATA(ls_gate).
      INSERT VALUE #( key    = |GATE_{ ls_gate-gate }|
                      title  = ls_gate-title
                      x      = ls_gate-x - 3
                      y      = ls_gate-y - '2.5'
                      width  = 6
                      height = 5 )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD traffic.

    TYPES:
      BEGIN OF ty_s_way,
        resource TYPE string,
        distance TYPE z2ui5_cl_cci_floor_plan=>ty_number,
      END OF ty_s_way.
    DATA lt_way TYPE HASHED TABLE OF ty_s_way WITH UNIQUE KEY resource.

    " the colours of the resources that have work, in turn
    DATA(lt_color) = VALUE string_table( ( `#0a6ed1` ) ( `#e9730c` ) ( `#925ace` ) ( `#1e8a8a` ) ( `#d04343` ) ).

    LOOP AT resources INTO DATA(ls_resource) WHERE last_bin IS NOT INITIAL.

      DATA(ls_marker) = VALUE z2ui5_cl_cci_floor_plan=>ty_s_marker(
          key      = ls_resource-resource
          " two characters in the dot, the resource and its rate beside it
          text     = substring( val = ls_resource-resource
                                off = nmax( val1 = 0
                                            val2 = strlen( ls_resource-resource ) - 2 ) )
          title    = |{ ls_resource-resource }{ COND #( WHEN ls_resource-user IS NOT INITIAL
                                                         THEN | { ls_resource-tasks_hour }/h| ) }|
          disabled = xsdbool( ls_resource-user IS INITIAL ) ).

      " on a lane, or on a gate - else not on this plan
      IF line_exists( items[ key = ls_resource-last_bin ] ).
        ls_marker-at = ls_resource-last_bin.
      ELSE.
        DATA(ls_gate) = VALUE #( areas[ key = |GATE_{ ls_resource-last_bin }| ] OPTIONAL ).
        IF ls_gate IS INITIAL.
          CONTINUE.
        ENDIF.
        ls_marker-x = ls_gate-x + ls_gate-width / 2.
        ls_marker-y = ls_gate-y + ls_gate-height / 2.
      ENDIF.
      IF ls_marker-disabled = abap_false.
        DATA(lv_color) = ( lines( result-markers ) MOD lines( lt_color ) ) + 1.
        ls_marker-color = lt_color[ lv_color ].
      ENDIF.
      INSERT ls_marker INTO TABLE result-markers.

    ENDLOOP.

    LOOP AT tasks INTO DATA(ls_task) WHERE source_bin IS NOT INITIAL AND dest_bin IS NOT INITIAL.

      " who drives it: a way nobody asked to see is not worked out
      DATA(lv_resource) = VALUE #( orders[ warehouse_order = ls_task-warehouse_order ]-resource OPTIONAL ).
      DATA(ls_owner) = VALUE #( result-markers[ key = lv_resource ] OPTIONAL ).
      DATA(lv_drawn) = xsdbool( all_ways = abap_true OR ( resource IS NOT INITIAL AND lv_resource = resource ) ).
      IF lv_drawn = abap_false AND ls_owner IS INITIAL.
        CONTINUE.
      ENDIF.

      DATA(ls_line) = VALUE z2ui5_cl_cci_floor_plan=>ty_s_line(
          key    = ls_task-task
          dashed = abap_true
          arrow  = abap_true
          width  = 2
          color  = `#6a6d70` ).

      " the way: from item to item, a gate is a point
      DATA(lv_from) = COND string( WHEN line_exists( items[ key = ls_task-source_bin ] ) THEN ls_task-source_bin ).
      DATA(lv_to)   = COND string( WHEN line_exists( items[ key = ls_task-dest_bin ] ) THEN ls_task-dest_bin ).
      DATA(ls_from) = VALUE #( areas[ key = |GATE_{ ls_task-source_bin }| ] OPTIONAL ).
      DATA(ls_to)   = VALUE #( areas[ key = |GATE_{ ls_task-dest_bin }| ] OPTIONAL ).
      IF ( lv_from IS INITIAL AND ls_from IS INITIAL ) OR ( lv_to IS INITIAL AND ls_to IS INITIAL ).
        CONTINUE.
      ENDIF.

      DATA(ls_route) = z2ui5_cl_cci_floor_route=>shortest(
          items      = items
          areas      = areas
          from       = lv_from
          from_point = VALUE #( x = ls_from-x + ls_from-width / 2
                                y = ls_from-y + ls_from-height / 2 )
          to         = lv_to
          to_point   = VALUE #( x = ls_to-x + ls_to-width / 2
                                y = ls_to-y + ls_to-height / 2 )
          cell       = '0.8' ).
      IF ls_route-found = abap_false.
        CONTINUE.
      ENDIF.
      ls_line-points = ls_route-points.
      " the length of the way, at its middle
      ls_line-title  = |{ round( val = ls_route-distance
                                 dec = 0 ) } m|.

      " the work of a forklift on the plan in its colour, drawn through
      IF ls_owner-color IS NOT INITIAL.
        ls_line-color  = ls_owner-color.
        ls_line-dashed = abap_false.
        ls_line-width  = 3.
      ENDIF.
      IF lv_drawn = abap_true.
        INSERT ls_line INTO TABLE result-lines.
      ENDIF.

      IF ls_owner IS NOT INITIAL.
        ASSIGN lt_way[ resource = lv_resource ] TO FIELD-SYMBOL(<ls_way>).
        IF sy-subrc <> 0.
          INSERT VALUE #( resource = lv_resource ) INTO TABLE lt_way ASSIGNING <ls_way>.
        ENDIF.
        <ls_way>-distance = <ls_way>-distance + ls_route-distance.
      ENDIF.

    ENDLOOP.

    " many ways: their lengths would lie over the names of the lanes
    IF lines( result-lines ) > c_way_titles.
      LOOP AT result-lines ASSIGNING FIELD-SYMBOL(<ls_line>).
        CLEAR <ls_line>-title.
      ENDLOOP.
    ENDIF.

    " a forklift says how far its own ways lead it
    LOOP AT lt_way INTO DATA(ls_way).
      ASSIGN result-markers[ key = ls_way-resource ] TO FIELD-SYMBOL(<ls_marker>).
      IF sy-subrc = 0.
        <ls_marker>-title = |{ <ls_marker>-title }, { round( val = ls_way-distance
                                                             dec = 0 ) } m|.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD hall_3d.

    DATA lv_width TYPE z2ui5_cl_cci_hall_3d=>ty_number.
    DATA lv_depth TYPE z2ui5_cl_cci_hall_3d=>ty_number.

    LOOP AT items INTO DATA(ls_item).
      INSERT VALUE #( key      = ls_item-key
                      x        = ls_item-x
                      y        = ls_item-y
                      width    = ls_item-width
                      depth    = ls_item-height
                      height   = c_stack_height
                      fill     = nmax( val1 = 0
                                       val2 = nmin( val1 = ls_item-fill
                                                    val2 = 1 ) )
                      state    = ls_item-state
                      color    = ls_item-color
                      title    = ls_item-title
                      text     = condense( |{ ls_item-text } { ls_item-info }| )
                      disabled = ls_item-disabled ) INTO TABLE result-boxes.
      lv_width = nmax( val1 = lv_width
                       val2 = ls_item-x + ls_item-width ).
      lv_depth = nmax( val1 = lv_depth
                       val2 = ls_item-y + ls_item-height ).
    ENDLOOP.

    LOOP AT areas INTO DATA(ls_area).
      IF ls_area-key CP `GATE_*`.
        INSERT VALUE #( key    = ls_area-key
                        x      = ls_area-x
                        y      = ls_area-y
                        width  = ls_area-width
                        depth  = ls_area-height
                        height = c_door_height
                        state  = z2ui5_cl_cci_hall_3d=>cs_state-information
                        title  = ls_area-title ) INTO TABLE result-doors.
      ENDIF.
      lv_width = nmax( val1 = lv_width
                       val2 = ls_area-x + ls_area-width ).
      lv_depth = nmax( val1 = lv_depth
                       val2 = ls_area-y + ls_area-height ).
    ENDLOOP.

    " a forklift stands in the middle of its lane, or where the plan put it
    LOOP AT traffic-markers INTO DATA(ls_marker).
      DATA(ls_3d) = VALUE z2ui5_cl_cci_hall_3d=>ty_s_marker( key   = ls_marker-key
                                                            x     = ls_marker-x
                                                            y     = ls_marker-y
                                                            color = ls_marker-color
                                                            title = ls_marker-key
                                                            state = COND #( WHEN ls_marker-disabled = abap_true
                                                                            THEN z2ui5_cl_cci_hall_3d=>cs_state-none
                                                                            ELSE z2ui5_cl_cci_hall_3d=>cs_state-warning ) ).
      IF ls_marker-at IS NOT INITIAL.
        DATA(ls_at) = VALUE #( items[ key = ls_marker-at ] OPTIONAL ).
        IF ls_at IS INITIAL.
          CONTINUE.
        ENDIF.
        ls_3d-x = ls_at-x + ls_at-width / 2.
        ls_3d-y = ls_at-y + ls_at-height / 2.
      ENDIF.
      INSERT ls_3d INTO TABLE result-markers.
    ENDLOOP.

    LOOP AT traffic-lines INTO DATA(ls_line) WHERE points IS NOT INITIAL.
      INSERT VALUE #( key    = ls_line-key
                      points = VALUE #( FOR p IN ls_line-points ( x = p-x y = p-y ) )
                      color  = ls_line-color ) INTO TABLE result-routes.
    ENDLOOP.

    result-width = condense( |{ lv_width DECIMALS = 0 }| ).
    result-depth = condense( |{ lv_depth DECIMALS = 0 }| ).

  ENDMETHOD.

  METHOD legend.

    result = SWITCH #( mode
                       WHEN cs_mode-old      THEN `Green: no old stock - orange: partly - red: more than half`
                       WHEN cs_mode-abc      THEN `Green: A - blue: B - orange: C`
                       WHEN cs_mode-compress THEN `Red: quick win - orange: fits into the other lanes of the material`
                       WHEN cs_mode-count    THEN `Green: counted this year - orange: not yet`
                       WHEN cs_mode-zone     THEN `Green: in the right place - red: A material far from the door - orange: C material at the door`
                       WHEN cs_mode-moves    THEN `Movements in 30 days - red: many - orange: medium - blue: few`
                       WHEN cs_mode-fifo     THEN `Red: old stock stands behind young stock`
                       WHEN cs_mode-tasks    THEN `Red: open warehouse tasks from or to the lane`
                       ELSE `Green: occupied - orange: up to 25 % - red: over 100 %` ).

    IF mode = cs_mode-zone AND advice IS BOUND.
      result = |{ result } - A at the door: { advice->a_lanes_near } of { advice->a_lanes } lanes|.
    ENDIF.

  ENDMETHOD.

  METHOD state_of.

    IF lane-inactive = abap_true OR lane-taken_by IS NOT INITIAL.
      result = z2ui5_cl_cci_floor_plan=>cs_state-none.
      RETURN.
    ENDIF.

    " these modes say something about an empty lane as well
    CASE mode.

      WHEN cs_mode-tasks.
        result = COND #( WHEN lane-open_tasks > 0
                         THEN z2ui5_cl_cci_floor_plan=>cs_state-error
                         ELSE z2ui5_cl_cci_floor_plan=>cs_state-none ).
        RETURN.

      WHEN cs_mode-count.
        result = COND #( WHEN lane-counted = abap_true
                         THEN z2ui5_cl_cci_floor_plan=>cs_state-success
                         ELSE z2ui5_cl_cci_floor_plan=>cs_state-warning ).
        RETURN.

      WHEN cs_mode-moves.
        IF advice IS BOUND.
          result = SWITCH #( VALUE #( advice->t_heat[ lane = lane-lane ]-level OPTIONAL )
                             WHEN 3 THEN z2ui5_cl_cci_floor_plan=>cs_state-error
                             WHEN 2 THEN z2ui5_cl_cci_floor_plan=>cs_state-warning
                             WHEN 1 THEN z2ui5_cl_cci_floor_plan=>cs_state-information
                             ELSE z2ui5_cl_cci_floor_plan=>cs_state-none ).
        ENDIF.
        RETURN.

    ENDCASE.

    IF lane-hu_count = 0.
      result = z2ui5_cl_cci_floor_plan=>cs_state-none.
      RETURN.
    ENDIF.

    CASE mode.

      WHEN cs_mode-old.
        result = COND #( WHEN lane-old_share > '0.5' THEN z2ui5_cl_cci_floor_plan=>cs_state-error
                         WHEN lane-old_share > 0     THEN z2ui5_cl_cci_floor_plan=>cs_state-warning
                         ELSE z2ui5_cl_cci_floor_plan=>cs_state-success ).

      WHEN cs_mode-abc.
        result = SWITCH #( lane-abc
                           WHEN `A` THEN z2ui5_cl_cci_floor_plan=>cs_state-success
                           WHEN `B` THEN z2ui5_cl_cci_floor_plan=>cs_state-information
                           ELSE z2ui5_cl_cci_floor_plan=>cs_state-warning ).

      WHEN cs_mode-compress.
        result = COND #( WHEN lane-quick_win = abap_true THEN z2ui5_cl_cci_floor_plan=>cs_state-error
                         WHEN lane-compress = abap_true  THEN z2ui5_cl_cci_floor_plan=>cs_state-warning
                         ELSE z2ui5_cl_cci_floor_plan=>cs_state-none ).

      WHEN cs_mode-zone.
        IF advice IS BOUND.
          result = SWITCH #( VALUE #( advice->t_zone[ lane = lane-lane ]-status OPTIONAL )
                             WHEN zcerp_cl_ewm_whm_advice=>cs_zone-a_far  THEN z2ui5_cl_cci_floor_plan=>cs_state-error
                             WHEN zcerp_cl_ewm_whm_advice=>cs_zone-c_near THEN z2ui5_cl_cci_floor_plan=>cs_state-warning
                             ELSE z2ui5_cl_cci_floor_plan=>cs_state-success ).
        ENDIF.

      WHEN cs_mode-fifo.
        result = z2ui5_cl_cci_floor_plan=>cs_state-none.
        IF advice IS BOUND.
          IF line_exists( advice->t_fifo[ lane = lane-lane ] ).
            result = z2ui5_cl_cci_floor_plan=>cs_state-error.
          ENDIF.
        ENDIF.

      WHEN OTHERS.
        result = COND #( WHEN lane-fill > 1 THEN z2ui5_cl_cci_floor_plan=>cs_state-error
                         WHEN lane-fill <= zcerp_cl_ewm_whm_calc=>c_quick_win_fill THEN z2ui5_cl_cci_floor_plan=>cs_state-warning
                         ELSE z2ui5_cl_cci_floor_plan=>cs_state-success ).

    ENDCASE.

  ENDMETHOD.

  METHOD note_of.

    DATA lt_note TYPE string_table.

    IF lane-inactive = abap_true.
      INSERT `inactive` INTO TABLE lt_note.
    ENDIF.
    IF lane-locked = abap_true.
      INSERT `blocked` INTO TABLE lt_note.
    ENDIF.
    IF lane-quick_win = abap_true.
      INSERT `Quick Win` INTO TABLE lt_note.
    ENDIF.
    IF lane-mixed = abap_true.
      INSERT `several materials` INTO TABLE lt_note.
    ENDIF.
    IF lane-takes IS NOT INITIAL.
      INSERT |overwidth, also occupies { lane-takes }| INTO TABLE lt_note.
    ELSEIF lane-neighbour_open = abap_true.
      INSERT `overwidth, clarify the neighbouring lane` INTO TABLE lt_note.
    ENDIF.
    IF lane-taken_by IS NOT INITIAL.
      INSERT |also occupied by { lane-taken_by }| INTO TABLE lt_note.
    ENDIF.
    IF lane-target IS NOT INITIAL AND lane-material IS NOT INITIAL AND lane-target <> lane-material.
      INSERT `other material than intended` INTO TABLE lt_note.
    ENDIF.
    IF lane-open_tasks = 1.
      INSERT `1 open warehouse task` INTO TABLE lt_note.
    ELSEIF lane-open_tasks > 1.
      INSERT |{ lane-open_tasks } open warehouse tasks| INTO TABLE lt_note.
    ENDIF.

    result = concat_lines_of( table = lt_note
                              sep   = `, ` ).

  ENDMETHOD.

  METHOD number.

    " German, whatever the user's settings say: the screen is German, and
    " so is the CSV file spreadsheet has to read.
    " As a whole number of the smallest unit shown: a packed number rounds
    " when it is assigned, and a whole number prints the same everywhere.
    DATA lv_scaled TYPE p LENGTH 16 DECIMALS 0.
    DATA lv_fraction TYPE string.

    DATA(lv_factor) = ipow( base = 10
                            exp  = decimals ).
    lv_scaled = abs( val ) * lv_factor.

    DATA(lv_whole) = |{ lv_scaled DIV lv_factor }|.
    IF decimals > 0.
      lv_fraction = |{ lv_scaled MOD lv_factor }|.
      WHILE strlen( lv_fraction ) < decimals.
        lv_fraction = |0{ lv_fraction }|.
      ENDWHILE.
    ENDIF.

    DATA(lv_left) = strlen( lv_whole ).
    WHILE lv_left > 3.
      lv_left  = lv_left - 3.
      lv_whole = |{ substring( val = lv_whole len = lv_left ) }.{ substring( val = lv_whole off = lv_left ) }|.
    ENDWHILE.

    result = COND #( WHEN lv_fraction IS INITIAL THEN lv_whole ELSE |{ lv_whole },{ lv_fraction }| ).
    IF val < 0 AND lv_scaled <> 0.
      result = |-{ result }|.
    ENDIF.

  ENDMETHOD.

  METHOD volume.

    result = |{ number( val      = val
                        decimals = decimals ) } m³|.

  ENDMETHOD.

  METHOD percent.

    result = |{ number( val * 100 ) } %|.

  ENDMETHOD.

  METHOD date.

    result = COND #( WHEN val IS NOT INITIAL THEN |{ val+6(2) }.{ val+4(2) }.{ val(4) }| ).

  ENDMETHOD.

ENDCLASS.
