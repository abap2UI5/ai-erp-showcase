"! <p class="shorttext synchronized" lang="en">Warehouse monitor - proposals and outlook</p>
"!
"! What the key figures of <em>zcerp_cl_ewm_whm_calc</em> lead to: not "six lanes
"! could be emptied" but "move these eight packages from here to there".
"!
"! <ul>
"! <li>proposals - which lanes to empty into which, where old packages stand
"! behind young ones, which lanes to count next, where the floor and the plan
"! disagree, where a material should be put away, where the data has
"! gaps</li>
"! <li>outlook - how long each material lasts, when the storage is full,
"! whether tomorrow's production has a place to go</li>
"! <li>looking back - the fill level over eight weeks, the plan as it was on
"! any of those days, the lanes nothing has moved in</li>
"! <li>position - whether the fast materials lie near a gate, how busy each
"! lane is</li>
"! <li>money - what is tied up in very old stock, what the unused space
"! costs</li>
"! </ul>
"!
"! Like the calculation it knows no screen and no database: it reads the
"! figures from <em>zcerp_cl_ewm_whm_calc</em> after its run( ), and the rest through
"! <em>zcerp_if_ewm_whm_source</em>.
CLASS zcerp_cl_ewm_whm_advice DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES ty_number TYPE zcerp_if_ewm_whm_source=>ty_number.
    TYPES ty_amount TYPE zcerp_if_ewm_whm_source=>ty_amount.

    CONSTANTS:
      "! Values of ty_s_range-status
      BEGIN OF cs_range,
        ok    TYPE string VALUE `OK`,
        "! lasts less than cs_limit-range_short days
        short TYPE string VALUE `SHORT`,
        "! lasts more than cs_limit-range_long days
        long  TYPE string VALUE `LONG`,
        "! nothing is planned to go out
        none  TYPE string VALUE `NONE`,
      END OF cs_range.

    CONSTANTS:
      "! Values of ty_s_space-status
      BEGIN OF cs_space,
        "! fits into the lanes the material lies in
        own  TYPE string VALUE `OWN`,
        "! needs a lane that is empty now
        free TYPE string VALUE `FREE`,
        "! there is no place for it
        none TYPE string VALUE `NONE`,
      END OF cs_space.

    CONSTANTS:
      "! Values of ty_s_zone-status
      BEGIN OF cs_zone,
        ok     TYPE string VALUE `OK`,
        "! an A material that does not lie in the third nearest to a gate
        a_far  TYPE string VALUE `A_FAR`,
        "! a C material that takes a place near a gate
        c_near TYPE string VALUE `C_NEAR`,
      END OF cs_zone.

    CONSTANTS:
      "! Values of ty_s_putaway-reason
      BEGIN OF cs_putaway,
        "! the material lies there already and there is room
        same TYPE string VALUE `SAME`,
        "! an empty lane the package fits into
        free TYPE string VALUE `FREE`,
      END OF cs_putaway.

    CONSTANTS:
      "! Values of ty_s_quality-key
      BEGIN OF cs_quality,
        no_date     TYPE string VALUE `NO_DATE`,
        no_size     TYPE string VALUE `NO_SIZE`,
        no_lane     TYPE string VALUE `NO_LANE`,
        no_material TYPE string VALUE `NO_MATERIAL`,
        no_geometry TYPE string VALUE `NO_GEOMETRY`,
      END OF cs_quality.

    CONSTANTS:
      BEGIN OF cs_limit,
        "! a material that lasts fewer days runs out
        range_short  TYPE i VALUE 3,
        "! a material that lasts more days is overstocked
        range_long   TYPE i VALUE 60,
        "! the days the fill level is looked ahead
        curve_days   TYPE i VALUE 14,
        "! a lane nothing moved in for so many days is a slow one
        slow_days    TYPE i VALUE 30,
        "! stock older than this ties capital up
        capital_days TYPE i VALUE 180,
        "! the lanes proposed for the next stock count
        count_lanes  TYPE i VALUE 15,
      END OF cs_limit.

    TYPES:
      "! Empty one lane into others of its material
      BEGIN OF ty_s_move,
        source        TYPE string,
        "! the lanes that take the stock, in the order to fill them
        targets       TYPE string_table,
        material      TYPE string,
        material_name TYPE string,
        hus           TYPE i,
        quantity      TYPE ty_number,
        "! the capacity that is free afterwards
        gain          TYPE ty_number,
      END OF ty_s_move.
    TYPES ty_t_move TYPE STANDARD TABLE OF ty_s_move WITH EMPTY KEY.

    TYPES:
      "! Old packages that stand behind young ones
      BEGIN OF ty_s_fifo,
        lane          TYPE string,
        material_name TYPE string,
        "! age of the oldest package in days
        oldest        TYPE i,
        "! young packages that would have to be moved to reach it
        in_front      TYPE i,
        "! the old stock behind them, in cubic metres
        quantity      TYPE ty_number,
      END OF ty_s_fifo.
    TYPES ty_t_fifo TYPE STANDARD TABLE OF ty_s_fifo WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_count,
        lane       TYPE string,
        hus        TYPE i,
        last_count TYPE d,
      END OF ty_s_count.
    TYPES ty_t_count TYPE STANDARD TABLE OF ty_s_count WITH EMPTY KEY.

    TYPES:
      "! A lane that holds another material than it is meant for
      BEGIN OF ty_s_target,
        lane          TYPE string,
        target        TYPE string,
        target_name   TYPE string,
        material      TYPE string,
        material_name TYPE string,
        quantity      TYPE ty_number,
      END OF ty_s_target.
    TYPES ty_t_target TYPE STANDARD TABLE OF ty_s_target WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_quality,
        "! a value of cs_quality
        key    TYPE string,
        count  TYPE i,
        "! the first three it concerns
        sample TYPE string,
      END OF ty_s_quality.
    TYPES ty_t_quality TYPE STANDARD TABLE OF ty_s_quality WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_range,
        material      TYPE string,
        material_name TYPE string,
        quantity      TYPE ty_number,
        "! planned to go out in the next seven days
        out_week      TYPE ty_number,
        "! days the stock lasts at that rate
        days          TYPE i,
        "! a value of cs_range
        status        TYPE string,
      END OF ty_s_range.
    TYPES ty_t_range TYPE STANDARD TABLE OF ty_s_range WITH EMPTY KEY.

    TYPES:
      "! A day of the outlook
      BEGIN OF ty_s_day,
        day          TYPE d,
        quantity_in  TYPE ty_number,
        quantity_out TYPE ty_number,
        "! the stock at the end of the day
        quantity     TYPE ty_number,
        fill         TYPE ty_number,
      END OF ty_s_day.
    TYPES ty_t_day TYPE STANDARD TABLE OF ty_s_day WITH EMPTY KEY.

    TYPES:
      "! What comes from production today and tomorrow, and where it can go
      BEGIN OF ty_s_space,
        material      TYPE string,
        material_name TYPE string,
        quantity_in   TYPE ty_number,
        "! free in the lanes the material lies in
        free_own      TYPE ty_number,
        "! empty lanes its packages fit into
        free_lanes    TYPE i,
        "! a value of cs_space
        status        TYPE string,
      END OF ty_s_space.
    TYPES ty_t_space TYPE STANDARD TABLE OF ty_s_space WITH EMPTY KEY.

    TYPES:
      "! The storage on a day in the past
      BEGIN OF ty_s_trend,
        day       TYPE d,
        quantity  TYPE ty_number,
        fill      TYPE ty_number,
        old_share TYPE ty_number,
      END OF ty_s_trend.
    TYPES ty_t_trend TYPE STANDARD TABLE OF ty_s_trend WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_slow,
        lane          TYPE string,
        material_name TYPE string,
        last_move     TYPE d,
        days          TYPE i,
        quantity      TYPE ty_number,
        value         TYPE ty_amount,
      END OF ty_s_slow.
    TYPES ty_t_slow TYPE STANDARD TABLE OF ty_s_slow WITH EMPTY KEY.

    TYPES:
      "! Very old stock of one material in one lane
      BEGIN OF ty_s_capital,
        lane          TYPE string,
        material      TYPE string,
        material_name TYPE string,
        "! age of the oldest package in days
        oldest        TYPE i,
        quantity      TYPE ty_number,
        value         TYPE ty_amount,
      END OF ty_s_capital.
    TYPES ty_t_capital TYPE STANDARD TABLE OF ty_s_capital WITH EMPTY KEY.

    TYPES:
      "! Where a lane lies, and whether its material belongs there
      BEGIN OF ty_s_zone,
        lane     TYPE string,
        "! metres to the nearest gate
        distance TYPE ty_number,
        "! 1 is the third of the lanes nearest to a gate, 3 the farthest
        zone     TYPE i,
        "! a value of cs_zone
        status   TYPE string,
      END OF ty_s_zone.
    TYPES ty_t_zone TYPE HASHED TABLE OF ty_s_zone WITH UNIQUE KEY lane.

    TYPES:
      BEGIN OF ty_s_heat,
        lane  TYPE string,
        moves TYPE i,
        "! 0 nothing moved, 1 the quietest third, 3 the busiest
        level TYPE i,
      END OF ty_s_heat.
    TYPES ty_t_heat TYPE HASHED TABLE OF ty_s_heat WITH UNIQUE KEY lane.

    TYPES:
      BEGIN OF ty_s_putaway,
        lane   TYPE string,
        "! a value of cs_putaway
        reason TYPE string,
        "! cubic metres that still fit
        free   TYPE ty_number,
      END OF ty_s_putaway.
    TYPES ty_t_putaway TYPE STANDARD TABLE OF ty_s_putaway WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_past,
        lane     TYPE string,
        quantity TYPE ty_number,
      END OF ty_s_past.
    TYPES ty_t_past TYPE HASHED TABLE OF ty_s_past WITH UNIQUE KEY lane.

    DATA t_move    TYPE ty_t_move READ-ONLY.
    DATA t_fifo    TYPE ty_t_fifo READ-ONLY.
    DATA t_count   TYPE ty_t_count READ-ONLY.
    DATA t_target  TYPE ty_t_target READ-ONLY.
    DATA t_quality TYPE ty_t_quality READ-ONLY.
    DATA t_range   TYPE ty_t_range READ-ONLY.
    DATA t_day     TYPE ty_t_day READ-ONLY.
    DATA t_space   TYPE ty_t_space READ-ONLY.
    DATA t_trend   TYPE ty_t_trend READ-ONLY.
    DATA t_slow    TYPE ty_t_slow READ-ONLY.
    DATA t_capital TYPE ty_t_capital READ-ONLY.
    DATA t_zone    TYPE ty_t_zone READ-ONLY.
    DATA t_heat    TYPE ty_t_heat READ-ONLY.

    "! the first day of the outlook on which the stock is above the
    "! capacity; initial when it stays below
    DATA full_day      TYPE d READ-ONLY.
    "! the capacity that is free after all moves of t_move
    DATA move_gain     TYPE ty_number READ-ONLY.
    "! value of all stock older than cs_limit-capital_days
    DATA capital_value TYPE ty_amount READ-ONLY.
    "! capacity of the active lanes that is not used, and what it costs
    "! per month
    DATA air_quantity  TYPE ty_number READ-ONLY.
    DATA air_cost      TYPE ty_amount READ-ONLY.
    "! lanes with an A material, and how many of them lie near a gate
    DATA a_lanes       TYPE i READ-ONLY.
    DATA a_lanes_near  TYPE i READ-ONLY.

    "! @parameter source | where the stock, the plan and the history are
    "! @parameter calc   | the figures - after its run( )
    METHODS constructor
      IMPORTING
        source TYPE REF TO zcerp_if_ewm_whm_source
        calc   TYPE REF TO zcerp_cl_ewm_whm_calc.

    "! Works everything out, as of the day and the old stock limit the
    "! calculation ran with.
    METHODS run
      IMPORTING
        key_date TYPE d
        old_days TYPE i.

    "! Where to put a material away: up to three lanes, the best first.
    METHODS putaway
      IMPORTING
        material      TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_putaway.

    "! What lay in every lane so many days ago.
    METHODS past
      IMPORTING
        days_back     TYPE i
      RETURNING
        VALUE(result) TYPE ty_t_past.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES ty_t_stock TYPE SORTED TABLE OF zcerp_if_ewm_whm_source=>ty_s_stock WITH NON-UNIQUE KEY lane seq.

    DATA mo_source   TYPE REF TO zcerp_if_ewm_whm_source.
    DATA mo_calc     TYPE REF TO zcerp_cl_ewm_whm_calc.
    DATA mv_key_date TYPE d.
    DATA mv_old_days TYPE i.
    DATA mt_stock    TYPE ty_t_stock.
    DATA mt_material TYPE zcerp_if_ewm_whm_source=>ty_t_material.
    DATA mt_plan     TYPE zcerp_if_ewm_whm_source=>ty_t_plan.
    DATA mt_history  TYPE zcerp_if_ewm_whm_source=>ty_t_history.

    METHODS moves_propose.
    METHODS fifo_find.
    METHODS count_propose.
    METHODS target_compare.
    METHODS quality_check.
    METHODS quality_add
      IMPORTING
        key TYPE string
        id  TYPE string.
    METHODS range_work_out.
    METHODS days_look_ahead.
    METHODS space_check.
    METHODS trend_read.
    METHODS slow_find.
    METHODS capital_sum.
    METHODS zones_rate.
    METHODS heat_rate.
    METHODS age_of
      IMPORTING
        gr_date       TYPE d
      RETURNING
        VALUE(result) TYPE i.
    METHODS is_free
      IMPORTING
        lane          TYPE zcerp_cl_ewm_whm_calc=>ty_s_lane
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS zcerp_cl_ewm_whm_advice IMPLEMENTATION.

  METHOD constructor.

    mo_source = source.
    mo_calc   = calc.

  ENDMETHOD.

  METHOD run.

    mv_key_date = key_date.
    mv_old_days = old_days.

    mt_stock    = mo_source->read_stock( ).
    mt_material = mo_source->read_materials( ).
    mt_plan     = mo_source->read_plan( ).
    mt_history  = mo_source->read_history( ).

    moves_propose( ).
    fifo_find( ).
    count_propose( ).
    target_compare( ).
    quality_check( ).
    range_work_out( ).
    days_look_ahead( ).
    space_check( ).
    trend_read( ).
    slow_find( ).
    capital_sum( ).
    zones_rate( ).
    heat_rate( ).

    air_quantity = mo_calc->s_total-capacity - mo_calc->s_total-quantity.
    IF air_quantity < 0.
      air_quantity = 0.
    ENDIF.
    air_cost = air_quantity * mo_source->read_cost_rate( ).

  ENDMETHOD.

  METHOD moves_propose.

    " Smallest lot first: it costs the fewest moves and frees a whole lane.
    " A lane takes stock from one lane only as far as it has room, a lane
    " that was emptied takes none, and a lane that took some is not emptied
    " afterwards - so the list can be worked off from top to bottom.
    TYPES:
      BEGIN OF ty_s_room,
        lane     TYPE string,
        material TYPE string,
        fill     TYPE ty_number,
        free     TYPE ty_number,
        used     TYPE abap_bool,
        emptied  TYPE abap_bool,
      END OF ty_s_room.
    DATA lt_room TYPE STANDARD TABLE OF ty_s_room WITH EMPTY KEY.

    CLEAR t_move.
    CLEAR move_gain.

    LOOP AT mo_calc->t_lane INTO DATA(ls_lane)
         WHERE material IS NOT INITIAL AND inactive = abap_false AND locked = abap_false.
      INSERT VALUE #( lane     = ls_lane-lane
                      material = ls_lane-material
                      fill     = ls_lane-fill
                      free     = ls_lane-capacity - ls_lane-quantity )
             INTO TABLE lt_room.
    ENDLOOP.
    " the fullest lane is topped up first
    SORT lt_room BY fill DESCENDING lane ASCENDING.

    DATA(lt_source) = mo_calc->t_lane.
    DELETE lt_source WHERE compress = abap_false OR locked = abap_true OR mixed = abap_true.
    SORT lt_source BY quantity ASCENDING lane ASCENDING.

    LOOP AT lt_source INTO DATA(ls_source).

      IF line_exists( lt_room[ lane = ls_source-lane used = abap_true ] ).
        CONTINUE.
      ENDIF.

      " does it fit into the others as they are now?
      DATA(lv_room) = REDUCE ty_number( INIT sum = CONV ty_number( 0 )
                                        FOR ls_room IN lt_room
                                        WHERE ( material = ls_source-material AND lane <> ls_source-lane
                                            AND emptied = abap_false AND free > 0 )
                                        NEXT sum = sum + ls_room-free ).
      IF lv_room < ls_source-quantity.
        CONTINUE.
      ENDIF.

      DATA(ls_move) = VALUE ty_s_move( source        = ls_source-lane
                                       material      = ls_source-material
                                       material_name = ls_source-material_name
                                       hus           = ls_source-hu_count
                                       quantity      = ls_source-quantity
                                       gain          = ls_source-capacity ).

      DATA(lv_left) = ls_source-quantity.
      LOOP AT lt_room ASSIGNING FIELD-SYMBOL(<room>)
           WHERE material = ls_source-material AND lane <> ls_source-lane
             AND emptied = abap_false AND free > 0.
        IF lv_left <= 0.
          EXIT.
        ENDIF.
        DATA(lv_taken) = nmin( val1 = lv_left
                               val2 = <room>-free ).
        <room>-free = <room>-free - lv_taken.
        <room>-used = abap_true.
        lv_left     = lv_left - lv_taken.
        INSERT <room>-lane INTO TABLE ls_move-targets.
      ENDLOOP.

      ASSIGN lt_room[ lane = ls_source-lane ] TO <room>.
      IF sy-subrc = 0.
        <room>-emptied = abap_true.
      ENDIF.

      INSERT ls_move INTO TABLE t_move.
      move_gain = move_gain + ls_move-gain.

    ENDLOOP.

  ENDMETHOD.

  METHOD fifo_find.

    " A lane is emptied from the front. Old packages with young ones in
    " front of them cannot be taken first - unless the young ones are
    " moved out of the way.
    CLEAR t_fifo.

    LOOP AT mo_calc->t_lane INTO DATA(ls_lane) WHERE hu_count > 0.

      DATA(ls_fifo) = VALUE ty_s_fifo( lane          = ls_lane-lane
                                       material_name = ls_lane-material_name ).
      DATA(lv_front_young) = 0.

      " from the front to the back: every old package met after a young
      " one stands behind it
      DATA(lt_lane) = VALUE zcerp_if_ewm_whm_source=>ty_t_stock( FOR ls_row IN mt_stock WHERE ( lane = ls_lane-lane ) ( ls_row ) ).
      SORT lt_lane BY seq DESCENDING.

      LOOP AT lt_lane INTO DATA(ls_stock).
        DATA(lv_age) = age_of( ls_stock-gr_date ).
        IF lv_age > mv_old_days.
          IF lv_front_young > 0.
            ls_fifo-quantity = ls_fifo-quantity + ls_stock-volume.
            ls_fifo-in_front = lv_front_young.
            IF lv_age > ls_fifo-oldest.
              ls_fifo-oldest = lv_age.
            ENDIF.
          ENDIF.
        ELSE.
          lv_front_young = lv_front_young + 1.
        ENDIF.
      ENDLOOP.

      IF ls_fifo-in_front > 0.
        INSERT ls_fifo INTO TABLE t_fifo.
      ENDIF.

    ENDLOOP.

    " what is reached with the fewest moves comes first
    SORT t_fifo BY in_front ASCENDING quantity DESCENDING lane ASCENDING.

  ENDMETHOD.

  METHOD count_propose.

    " not counted this year, and the quickest to count first: an empty
    " lane is counted by looking at it
    CLEAR t_count.

    DATA(lt_lane) = mo_calc->t_lane.
    DELETE lt_lane WHERE inactive = abap_true OR counted = abap_true.
    SORT lt_lane BY hu_count ASCENDING lane ASCENDING.

    LOOP AT lt_lane INTO DATA(ls_lane) TO cs_limit-count_lanes.
      INSERT VALUE #( lane       = ls_lane-lane
                      hus        = ls_lane-hu_count
                      last_count = ls_lane-last_count )
             INTO TABLE t_count.
    ENDLOOP.

  ENDMETHOD.

  METHOD target_compare.

    CLEAR t_target.

    LOOP AT mo_calc->t_lane INTO DATA(ls_lane)
         WHERE target IS NOT INITIAL AND material IS NOT INITIAL.
      IF ls_lane-material = ls_lane-target.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( lane          = ls_lane-lane
                      target        = ls_lane-target
                      target_name   = VALUE #( mt_material[ material = ls_lane-target ]-name OPTIONAL )
                      material      = ls_lane-material
                      material_name = ls_lane-material_name
                      quantity      = ls_lane-quantity )
             INTO TABLE t_target.
    ENDLOOP.

  ENDMETHOD.

  METHOD quality_check.

    " every kind of gap is listed, also the ones that do not occur - a zero
    " is an answer
    t_quality = VALUE #( ( key = cs_quality-no_date )
                         ( key = cs_quality-no_size )
                         ( key = cs_quality-no_lane )
                         ( key = cs_quality-no_material )
                         ( key = cs_quality-no_geometry ) ).

    LOOP AT mt_stock INTO DATA(ls_stock).
      IF ls_stock-gr_date IS INITIAL.
        quality_add( key = cs_quality-no_date
                     id  = ls_stock-hu ).
      ENDIF.
      IF NOT line_exists( mo_calc->t_lane[ lane = ls_stock-lane ] ).
        quality_add( key = cs_quality-no_lane
                     id  = ls_stock-hu ).
      ENDIF.
      IF NOT line_exists( mt_material[ material = ls_stock-material ] ).
        quality_add( key = cs_quality-no_material
                     id  = ls_stock-hu ).
      ENDIF.
    ENDLOOP.

    " a material without a size has no capacity - but only one that is
    " stored is a problem
    LOOP AT mt_material INTO DATA(ls_material)
         WHERE length_mm <= 0 OR width_mm <= 0 OR thickness <= 0 OR pieces <= 0.
      IF line_exists( mo_calc->t_material[ material = ls_material-material ] ).
        quality_add( key = cs_quality-no_size
                     id  = ls_material-material ).
      ENDIF.
    ENDLOOP.

    LOOP AT mo_calc->t_lane INTO DATA(ls_lane) WHERE width <= 0 OR height <= 0.
      quality_add( key = cs_quality-no_geometry
                   id  = ls_lane-lane ).
    ENDLOOP.

  ENDMETHOD.

  METHOD quality_add.

    ASSIGN t_quality[ key = key ] TO FIELD-SYMBOL(<quality>).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    <quality>-count = <quality>-count + 1.
    IF <quality>-count <= 3.
      <quality>-sample = COND #( WHEN <quality>-sample IS INITIAL THEN id ELSE |{ <quality>-sample }, { id }| ).
    ENDIF.

  ENDMETHOD.

  METHOD range_work_out.

    CLEAR t_range.

    LOOP AT mo_calc->t_material INTO DATA(ls_material).

      DATA(ls_range) = VALUE ty_s_range( material      = ls_material-material
                                         material_name = ls_material-name
                                         quantity      = ls_material-quantity ).

      LOOP AT mt_plan INTO DATA(ls_plan)
           WHERE material = ls_material-material AND direction = zcerp_if_ewm_whm_source=>cs_direction-out
             AND plan_date >= mv_key_date.
        IF ls_plan-plan_date - mv_key_date < 7.
          ls_range-out_week = ls_range-out_week + ls_plan-volume.
        ENDIF.
      ENDLOOP.

      IF ls_range-out_week <= 0.
        ls_range-status = cs_range-none.
      ELSE.
        ls_range-days   = ls_range-quantity * 7 / ls_range-out_week.
        ls_range-status = COND #( WHEN ls_range-days < cs_limit-range_short THEN cs_range-short
                                  WHEN ls_range-days > cs_limit-range_long  THEN cs_range-long
                                  ELSE cs_range-ok ).
      ENDIF.

      INSERT ls_range INTO TABLE t_range.

    ENDLOOP.

    " what runs out first comes first; what does not go out at all, last
    SORT t_range BY status DESCENDING days ASCENDING material ASCENDING.
    DATA(lt_none) = t_range.
    DELETE lt_none WHERE status <> cs_range-none.
    DELETE t_range WHERE status = cs_range-none.
    SORT t_range BY days ASCENDING material ASCENDING.
    INSERT LINES OF lt_none INTO TABLE t_range.

  ENDMETHOD.

  METHOD days_look_ahead.

    CLEAR t_day.
    CLEAR full_day.

    DATA(lv_quantity) = mo_calc->s_total-quantity.
    DATA(lv_capacity) = mo_calc->s_total-capacity.

    DO cs_limit-curve_days TIMES.

      DATA(ls_day) = VALUE ty_s_day( day = mv_key_date + sy-index - 1 ).

      LOOP AT mt_plan INTO DATA(ls_plan) WHERE plan_date = ls_day-day.
        IF ls_plan-direction = zcerp_if_ewm_whm_source=>cs_direction-in.
          ls_day-quantity_in = ls_day-quantity_in + ls_plan-volume.
        ELSE.
          ls_day-quantity_out = ls_day-quantity_out + ls_plan-volume.
        ENDIF.
      ENDLOOP.

      lv_quantity = lv_quantity + ls_day-quantity_in - ls_day-quantity_out.
      IF lv_quantity < 0.
        lv_quantity = 0.
      ENDIF.

      ls_day-quantity = lv_quantity.
      IF lv_capacity > 0.
        ls_day-fill = lv_quantity / lv_capacity.
      ENDIF.
      IF full_day IS INITIAL AND lv_capacity > 0 AND lv_quantity > lv_capacity.
        full_day = ls_day-day.
      ENDIF.

      INSERT ls_day INTO TABLE t_day.

    ENDDO.

  ENDMETHOD.

  METHOD space_check.

    " what production puts away today and tomorrow, per material
    CLEAR t_space.

    LOOP AT mt_plan INTO DATA(ls_plan)
         WHERE direction = zcerp_if_ewm_whm_source=>cs_direction-in AND plan_date >= mv_key_date.
      IF ls_plan-plan_date - mv_key_date > 1.
        CONTINUE.
      ENDIF.
      ASSIGN t_space[ material = ls_plan-material ] TO FIELD-SYMBOL(<space>).
      IF sy-subrc <> 0.
        INSERT VALUE #( material = ls_plan-material ) INTO TABLE t_space ASSIGNING <space>.
      ENDIF.
      <space>-quantity_in = <space>-quantity_in + ls_plan-volume.
    ENDLOOP.

    LOOP AT t_space ASSIGNING <space>.

      DATA(ls_material) = VALUE #( mt_material[ material = <space>-material ] OPTIONAL ).
      <space>-material_name = ls_material-name.

      " room in the lanes it lies in: not the locked ones
      LOOP AT mo_calc->t_lane INTO DATA(ls_lane)
           WHERE material = <space>-material AND inactive = abap_false AND locked = abap_false.
        IF ls_lane-capacity > ls_lane-quantity.
          <space>-free_own = <space>-free_own + ls_lane-capacity - ls_lane-quantity.
        ENDIF.
      ENDLOOP.

      LOOP AT mo_calc->t_lane INTO ls_lane.
        IF is_free( ls_lane ) = abap_false.
          CONTINUE.
        ENDIF.
        IF zcerp_cl_ewm_whm_calc=>capacity( lane     = CORRESPONDING #( ls_lane )
                                           material = ls_material )-overwidth = abap_false.
          <space>-free_lanes = <space>-free_lanes + 1.
        ENDIF.
      ENDLOOP.

      <space>-status = COND #( WHEN <space>-free_own >= <space>-quantity_in THEN cs_space-own
                               WHEN <space>-free_lanes > 0                  THEN cs_space-free
                               ELSE cs_space-none ).

    ENDLOOP.

    SORT t_space BY status ASCENDING quantity_in DESCENDING material ASCENDING.

  ENDMETHOD.

  METHOD trend_read.

    " one point a week, the oldest first, today last
    CLEAR t_trend.

    DATA(lv_capacity) = mo_calc->s_total-capacity.

    DO 9 TIMES.

      DATA(ls_trend) = VALUE ty_s_trend( day = mv_key_date - ( 9 - sy-index ) * 7 ).
      DATA(lv_old) = CONV ty_number( 0 ).
      DATA(lv_found) = abap_false.

      LOOP AT mt_history INTO DATA(ls_history) WHERE hist_date = ls_trend-day.
        ls_trend-quantity = ls_trend-quantity + ls_history-quantity.
        lv_old            = lv_old + ls_history-old_quantity.
        lv_found          = abap_true.
      ENDLOOP.

      IF lv_found = abap_false.
        CONTINUE.
      ENDIF.

      IF lv_capacity > 0.
        ls_trend-fill = ls_trend-quantity / lv_capacity.
      ENDIF.
      IF ls_trend-quantity > 0.
        ls_trend-old_share = lv_old / ls_trend-quantity.
      ENDIF.
      INSERT ls_trend INTO TABLE t_trend.

    ENDDO.

  ENDMETHOD.

  METHOD slow_find.

    CLEAR t_slow.

    DATA(lt_activity) = mo_source->read_activity( ).

    LOOP AT mo_calc->t_lane INTO DATA(ls_lane) WHERE hu_count > 0.

      DATA(ls_activity) = VALUE #( lt_activity[ lane = ls_lane-lane ] OPTIONAL ).
      IF ls_activity-last_move IS INITIAL.
        CONTINUE.
      ENDIF.

      DATA(lv_days) = CONV i( mv_key_date - ls_activity-last_move ).
      IF lv_days < cs_limit-slow_days.
        CONTINUE.
      ENDIF.

      INSERT VALUE #( lane          = ls_lane-lane
                      material_name = ls_lane-material_name
                      last_move     = ls_activity-last_move
                      days          = lv_days
                      quantity      = ls_lane-quantity
                      value         = ls_lane-value )
             INTO TABLE t_slow.

    ENDLOOP.

    SORT t_slow BY days DESCENDING lane ASCENDING.

  ENDMETHOD.

  METHOD capital_sum.

    " very old stock, by lane and material - the ten that tie up most
    CLEAR t_capital.
    CLEAR capital_value.

    LOOP AT mt_stock INTO DATA(ls_stock).

      DATA(lv_age) = age_of( ls_stock-gr_date ).
      IF lv_age < cs_limit-capital_days.
        CONTINUE.
      ENDIF.

      capital_value = capital_value + ls_stock-value.

      ASSIGN t_capital[ lane     = ls_stock-lane
                        material = ls_stock-material ] TO FIELD-SYMBOL(<capital>).
      IF sy-subrc <> 0.
        INSERT VALUE #( lane          = ls_stock-lane
                        material      = ls_stock-material
                        material_name = VALUE #( mt_material[ material = ls_stock-material ]-name OPTIONAL ) )
               INTO TABLE t_capital ASSIGNING <capital>.
      ENDIF.

      <capital>-quantity = <capital>-quantity + ls_stock-volume.
      <capital>-value    = <capital>-value + ls_stock-value.
      IF lv_age > <capital>-oldest.
        <capital>-oldest = lv_age.
      ENDIF.

    ENDLOOP.

    SORT t_capital BY value DESCENDING lane ASCENDING.
    IF lines( t_capital ) > 10.
      DELETE t_capital FROM 11 TO lines( t_capital ).
    ENDIF.

  ENDMETHOD.

  METHOD zones_rate.

    " The lanes by their way to the nearest gate, in three equal parts. A
    " fast material belongs into the nearest part, a slow one not.
    TYPES:
      BEGIN OF ty_s_way,
        lane     TYPE string,
        distance TYPE ty_number,
      END OF ty_s_way.
    DATA lt_way TYPE STANDARD TABLE OF ty_s_way WITH EMPTY KEY.

    CLEAR t_zone.
    CLEAR a_lanes.
    CLEAR a_lanes_near.

    DATA(lt_gate) = mo_source->read_gates( ).
    IF lt_gate IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT mo_calc->t_lane INTO DATA(ls_lane) WHERE inactive = abap_false.

      DATA(lv_x) = CONV decfloat34( ls_lane-x + ls_lane-width / 2 ).
      DATA(lv_y) = CONV decfloat34( ls_lane-y + ls_lane-height / 2 ).
      DATA(lv_best) = CONV decfloat34( -1 ).

      LOOP AT lt_gate INTO DATA(ls_gate).
        DATA(lv_way) = CONV decfloat34( sqrt( ( lv_x - ls_gate-x ) ** 2 + ( lv_y - ls_gate-y ) ** 2 ) ).
        IF lv_best < 0 OR lv_way < lv_best.
          lv_best = lv_way.
        ENDIF.
      ENDLOOP.

      INSERT VALUE #( lane     = ls_lane-lane
                      distance = lv_best )
             INTO TABLE lt_way.

    ENDLOOP.

    SORT lt_way BY distance ASCENDING lane ASCENDING.
    DATA(lv_lanes) = lines( lt_way ).

    LOOP AT lt_way INTO DATA(ls_way).

      DATA(lv_zone) = ( sy-tabix - 1 ) * 3 DIV lv_lanes + 1.
      DATA(lv_abc) = VALUE #( mo_calc->t_lane[ lane = ls_way-lane ]-abc OPTIONAL ).

      INSERT VALUE #( lane     = ls_way-lane
                      distance = ls_way-distance
                      zone     = lv_zone
                      status   = COND #( WHEN lv_abc = `A` AND lv_zone > 1 THEN cs_zone-a_far
                                         WHEN lv_abc = `C` AND lv_zone = 1 THEN cs_zone-c_near
                                         ELSE cs_zone-ok ) )
             INTO TABLE t_zone.

      IF lv_abc = `A`.
        a_lanes = a_lanes + 1.
        IF lv_zone = 1.
          a_lanes_near = a_lanes_near + 1.
        ENDIF.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD heat_rate.

    " the lanes something moved in, by the number of moves, in three
    " equal parts
    CLEAR t_heat.

    DATA(lt_activity) = mo_source->read_activity( ).
    DELETE lt_activity WHERE moves <= 0.
    SORT lt_activity BY moves ASCENDING lane ASCENDING.
    DATA(lv_lanes) = lines( lt_activity ).

    LOOP AT lt_activity INTO DATA(ls_activity).
      INSERT VALUE #( lane  = ls_activity-lane
                      moves = ls_activity-moves
                      level = ( sy-tabix - 1 ) * 3 DIV lv_lanes + 1 )
             INTO TABLE t_heat.
    ENDLOOP.

  ENDMETHOD.

  METHOD putaway.

    DATA(ls_material) = VALUE #( mt_material[ material = material ] OPTIONAL ).
    IF ls_material IS INITIAL.
      RETURN.
    ENDIF.

    " 1. where it lies already and a package still fits - the fullest lane
    "    first, so that lanes get full instead of many getting started
    DATA(lt_same) = mo_calc->t_lane.
    DELETE lt_same WHERE material <> material OR inactive = abap_true OR locked = abap_true OR mixed = abap_true.
    SORT lt_same BY fill DESCENDING lane ASCENDING.

    LOOP AT lt_same INTO DATA(ls_lane).
      DATA(lv_package) = zcerp_cl_ewm_whm_calc=>capacity( lane     = CORRESPONDING #( ls_lane )
                                                         material = ls_material )-package_volume.
      IF ls_lane-capacity - ls_lane-quantity >= lv_package.
        INSERT VALUE #( lane   = ls_lane-lane
                        reason = cs_putaway-same
                        free   = ls_lane-capacity - ls_lane-quantity )
               INTO TABLE result.
      ENDIF.
    ENDLOOP.

    " 2. an empty lane it fits into - near a gate for a fast material, far
    "    from one for a slow material
    DATA(lv_abc) = VALUE #( mo_calc->t_material[ material = material ]-abc OPTIONAL ).
    DATA lt_free TYPE ty_t_putaway.

    LOOP AT mo_calc->t_lane INTO ls_lane.
      IF is_free( ls_lane ) = abap_false.
        CONTINUE.
      ENDIF.
      DATA(ls_capacity) = zcerp_cl_ewm_whm_calc=>capacity( lane     = CORRESPONDING #( ls_lane )
                                                          material = ls_material ).
      IF ls_capacity-overwidth = abap_true OR ls_capacity-volume <= 0.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( lane   = ls_lane-lane
                      reason = cs_putaway-free
                      free   = ls_capacity-volume )
             INTO TABLE lt_free.
    ENDLOOP.

    " sorted by the way to the gate; the lane number breaks a tie
    TYPES:
      BEGIN OF ty_s_order,
        distance TYPE ty_number,
        lane     TYPE string,
        free     TYPE ty_number,
      END OF ty_s_order.
    DATA lt_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

    lt_order = VALUE #( FOR ls_free IN lt_free
                        ( distance = VALUE #( t_zone[ lane = ls_free-lane ]-distance OPTIONAL )
                          lane     = ls_free-lane
                          free     = ls_free-free ) ).
    IF lv_abc = `C`.
      SORT lt_order BY distance DESCENDING lane ASCENDING.
    ELSE.
      SORT lt_order BY distance ASCENDING lane ASCENDING.
    ENDIF.

    LOOP AT lt_order INTO DATA(ls_order).
      INSERT VALUE #( lane   = ls_order-lane
                      reason = cs_putaway-free
                      free   = ls_order-free )
             INTO TABLE result.
    ENDLOOP.

    IF lines( result ) > 3.
      DELETE result FROM 4 TO lines( result ).
    ENDIF.

  ENDMETHOD.

  METHOD past.

    DATA(lv_day) = CONV d( mv_key_date - days_back ).

    LOOP AT mt_history INTO DATA(ls_history) WHERE hist_date = lv_day.
      INSERT VALUE #( lane     = ls_history-lane
                      quantity = ls_history-quantity )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD age_of.

    " no goods receipt date, no age
    result = COND #( WHEN gr_date IS NOT INITIAL THEN mv_key_date - gr_date ).

  ENDMETHOD.

  METHOD is_free.

    result = xsdbool( lane-inactive = abap_false AND lane-locked = abap_false
                  AND lane-hu_count = 0 AND lane-taken_by IS INITIAL ).

  ENDMETHOD.

ENDCLASS.
