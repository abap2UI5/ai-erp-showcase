"! <p class="shorttext synchronized" lang="en">Vertical lifts - what is calculated</p>
"!
"! What the apps of the vertical lifts calculate, without a screen and without
"! a system - so it is tested as it is:
"! <ul>
"! <li>a tray from above (z2ui5_cl_cci_floor_plan): its compartments on the
"! grid of 12 x 4 cells, the product and the stock of each, the one to reach
"! into pointed out, locked ones hatched</li>
"! <li>the stops of a lift: the open tasks grouped by tray, so that one stop
"! serves every order that needs that tray - the oldest work first</li>
"! <li>a combined label - product|batch|quantity in one barcode - split into
"! its fields</li>
"! <li>where goods go: the compartment that holds the product already, else a
"! free one; and for goods new to the lifts every tray rated - high enough,
"! not too heavy, a free compartment - with the reason why one does not fit</li>
"! <li>the lifts from the side: every tray a bar as high as the tray, filled as
"! far as its compartments hold goods - high trays that hold little are
"! pointed out</li>
"! <li>the open orders of the lifts with their lines and their age</li>
"! </ul>
CLASS zcerp_cl_ewm_lift_model DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The grid of a tray: columns across, rows in depth
    CONSTANTS c_columns TYPE i VALUE 12.
    CONSTANTS c_rows TYPE i VALUE 4.
    "! A cell of the grid in the units of the plan (mm)
    CONSTANTS c_cell TYPE i VALUE 100.
    "! A tray higher than this that holds less than c_little gives room away
    CONSTANTS c_high TYPE i VALUE 200.
    CONSTANTS c_little TYPE zcerp_cl_ewm_rack_model=>ty_share VALUE '0.3'.
    "! The height a tray without one is drawn with (mm)
    CONSTANTS c_default_height TYPE i VALUE 75.

    TYPES ty_share TYPE zcerp_cl_ewm_rack_model=>ty_share.

    " One stop of a lift: a tray that comes to the opening for its tasks
    TYPES:
      BEGIN OF ty_s_stop,
        tray   TYPE string,
        lift   TYPE string,
        tasks  TYPE zcerp_if_ewm_lift_source=>ty_t_task,
        orders TYPE string,
        " minutes of the oldest task
        age    TYPE i,
      END OF ty_s_stop.
    TYPES ty_t_stop TYPE STANDARD TABLE OF ty_s_stop WITH EMPTY KEY.

    " A combined label split into its fields
    TYPES:
      BEGIN OF ty_s_label,
        product  TYPE string,
        batch    TYPE string,
        quantity TYPE zcerp_if_ewm_lift_source=>ty_amount,
        " what is wrong with the scan - initial: it is a label
        error    TYPE string,
      END OF ty_s_label.

    " Where goods go
    TYPES:
      BEGIN OF ty_s_place,
        bin TYPE string,
        id  TYPE string,
      END OF ty_s_place.

    " A tray rated for goods new to the lifts
    TYPES:
      BEGIN OF ty_s_rating,
        bin         TYPE string,
        lift        TYPE string,
        height      TYPE i,
        free        TYPE i,
        weight_left TYPE zcerp_if_ewm_lift_source=>ty_amount,
        fits        TYPE abap_bool,
        " why it does not fit, or what speaks for it
        reason      TYPE string,
        " the lower the better
        rank        TYPE i,
      END OF ty_s_rating.
    TYPES ty_t_rating TYPE STANDARD TABLE OF ty_s_rating WITH EMPTY KEY.

    " An open order of the lifts
    TYPES:
      BEGIN OF ty_s_order,
        warehouse_order TYPE string,
        lifts TYPE string,
        trays TYPE i,
        lines TYPE i,
        kind  TYPE string,
        age   TYPE i,
      END OF ty_s_order.
    TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

    "! A tray from above: one item per compartment
    "! @parameter target | the compartment to reach into
    CLASS-METHODS tray_items
      IMPORTING
        bin           TYPE string
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        stock         TYPE zcerp_if_ewm_lift_source=>ty_t_stock
        target        TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.

    "! The outline of a tray
    CLASS-METHODS tray_areas
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.

    "! The compartment of a tray that holds a product - initial: none
    CLASS-METHODS compartment_of
      IMPORTING
        bin           TYPE string
        product       TYPE string
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
      RETURNING
        VALUE(result) TYPE string.

    "! The stops of a lift: its tasks out of a tray grouped by tray, the stop
    "! with the oldest task first
    "! @parameter lift | initial: every lift
    CLASS-METHODS stops
      IMPORTING
        tasks         TYPE zcerp_if_ewm_lift_source=>ty_t_task
        lift          TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_stop.

    "! A combined label product|batch|quantity - the batch may be empty
    CLASS-METHODS label_split
      IMPORTING
        scan          TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_label.

    "! Where goods of a product go: the compartment that holds the product on
    "! a tray without a putaway block, else the first free compartment - one
    "! with no product and no stock
    CLASS-METHODS putaway_place
      IMPORTING
        product       TYPE string
        lift          TYPE string OPTIONAL
        trays         TYPE zcerp_if_ewm_lift_source=>ty_t_tray
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        stock         TYPE zcerp_if_ewm_lift_source=>ty_t_stock
      RETURNING
        VALUE(result) TYPE ty_s_place.

    "! The free compartments of a tray: no product, no stock, not locked
    CLASS-METHODS free_compartments
      IMPORTING
        bin           TYPE string
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        stock         TYPE zcerp_if_ewm_lift_source=>ty_t_stock
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_lift_source=>ty_t_compartment.

    "! Every tray rated for goods new to the lifts: those that fit first, the
    "! lowest high enough before higher ones, then by free compartments
    "! @parameter height | how high the goods are (mm)
    "! @parameter weight | what they weigh together, in the unit of the trays
    CLASS-METHODS ratings
      IMPORTING
        trays         TYPE zcerp_if_ewm_lift_source=>ty_t_tray
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        stock         TYPE zcerp_if_ewm_lift_source=>ty_t_stock
        height        TYPE i
        weight        TYPE zcerp_if_ewm_lift_source=>ty_amount
      RETURNING
        VALUE(result) TYPE ty_t_rating.

    "! The share of the grid of a tray in compartments that hold goods
    CLASS-METHODS used_share
      IMPORTING
        bin           TYPE string
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        stock         TYPE zcerp_if_ewm_lift_source=>ty_t_stock
      RETURNING
        VALUE(result) TYPE ty_share.

    "! A high tray that holds little: room given away
    CLASS-METHODS gives_room_away
      IMPORTING
        tray          TYPE zcerp_if_ewm_lift_source=>ty_s_tray
        share         TYPE ty_share
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The lifts from the side: the front column of every lift, the trays one
    "! above the other, each as high as it is, filled as far as it is used
    "! @parameter only_waste | only the trays that give room away are marked
    CLASS-METHODS side_items
      IMPORTING
        trays         TYPE zcerp_if_ewm_lift_source=>ty_t_tray
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        stock         TYPE zcerp_if_ewm_lift_source=>ty_t_stock
        only_waste    TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.

    "! The outline of every lift of side_items
    CLASS-METHODS side_areas
      IMPORTING
        trays         TYPE zcerp_if_ewm_lift_source=>ty_t_tray
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.

    "! The open orders of the lifts, the oldest first
    CLASS-METHODS orders
      IMPORTING
        tasks         TYPE zcerp_if_ewm_lift_source=>ty_t_task
      RETURNING
        VALUE(result) TYPE ty_t_order.

    "! The lifts of the trays, sorted
    CLASS-METHODS lifts
      IMPORTING
        trays         TYPE zcerp_if_ewm_lift_source=>ty_t_tray
      RETURNING
        VALUE(result) TYPE string_table.

    "! The compartments of a template laid on a tray: the locked compartments
    "! of the tray stay, a compartment of the template that overlaps one of
    "! them is left out
    CLASS-METHODS template_apply
      IMPORTING
        bin           TYPE string
        template      TYPE zcerp_if_ewm_lift_source=>ty_t_template
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_lift_source=>ty_t_compartment.

    "! Whether compartments lie on the grid and do not overlap - initial: they do
    "! The first name A01 ... D12 that neither a compartment nor the template has
    CLASS-METHODS id_free
      IMPORTING
        taken         TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        template      TYPE zcerp_if_ewm_lift_source=>ty_t_template
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS layout_check
      IMPORTING
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
      RETURNING
        VALUE(result) TYPE string.

    "! A quantity as text, without trailing zeros
    CLASS-METHODS amount_text
      IMPORTING
        amount        TYPE zcerp_if_ewm_lift_source=>ty_amount
        unit          TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    CLASS-METHODS overlaps
      IMPORTING
        a             TYPE zcerp_if_ewm_lift_source=>ty_s_compartment
        b             TYPE zcerp_if_ewm_lift_source=>ty_s_compartment
      RETURNING
        VALUE(result) TYPE abap_bool.

    CLASS-METHODS holds_stock
      IMPORTING
        compartment   TYPE zcerp_if_ewm_lift_source=>ty_s_compartment
        stock         TYPE zcerp_if_ewm_lift_source=>ty_t_stock
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS zcerp_cl_ewm_lift_model IMPLEMENTATION.

  METHOD tray_items.

    DATA lv_quantity TYPE zcerp_if_ewm_lift_source=>ty_amount.
    DATA lv_unit     TYPE string.

    LOOP AT compartments INTO DATA(ls_cmp) WHERE bin = bin.
      CLEAR: lv_quantity, lv_unit.
      LOOP AT stock INTO DATA(ls_stock) WHERE bin = bin AND product = ls_cmp-product.
        lv_quantity = lv_quantity + ls_stock-quantity.
        lv_unit     = ls_stock-unit.
      ENDLOOP.
      DATA(ls_item) = VALUE z2ui5_cl_cci_floor_plan=>ty_s_item(
          key     = ls_cmp-id
          x       = ls_cmp-x * c_cell
          y       = ls_cmp-y * c_cell
          width   = ls_cmp-width * c_cell
          height  = ls_cmp-depth * c_cell
          title   = ls_cmp-id
          text    = COND #( WHEN ls_cmp-product IS NOT INITIAL THEN ls_cmp-product ELSE `free` )
          info    = COND #( WHEN ls_cmp-product IS NOT INITIAL THEN amount_text( amount = lv_quantity
                                                                                 unit   = lv_unit ) )
          blocked = ls_cmp-locked
          state   = COND #( WHEN ls_cmp-id = target THEN z2ui5_cl_cci_floor_plan=>cs_state-information
                            WHEN lv_quantity > 0 THEN z2ui5_cl_cci_floor_plan=>cs_state-success
                            ELSE z2ui5_cl_cci_floor_plan=>cs_state-none ) ).
      IF lv_quantity > 0.
        ls_item-fill = 1.
      ENDIF.
      INSERT ls_item INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD tray_areas.

    result = VALUE #( ( key    = `TRAY`
                        x      = 0
                        y      = 0
                        width  = c_columns * c_cell
                        height = c_rows * c_cell ) ).

  ENDMETHOD.

  METHOD compartment_of.

    LOOP AT compartments INTO DATA(ls_cmp) WHERE bin = bin AND product = product.
      result = ls_cmp-id.
      RETURN.
    ENDLOOP.

  ENDMETHOD.

  METHOD stops.

    LOOP AT tasks INTO DATA(ls_task) WHERE kind <> zcerp_cl_ewm_lift_source_live=>cs_kind-putaway.
      IF lift IS NOT INITIAL AND ls_task-lift <> lift.
        CONTINUE.
      ENDIF.
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_stop>) WITH KEY tray = ls_task-tray.
      IF sy-subrc <> 0.
        INSERT VALUE #( tray = ls_task-tray
                        lift = ls_task-lift ) INTO TABLE result ASSIGNING <ls_stop>.
      ENDIF.
      INSERT ls_task INTO TABLE <ls_stop>-tasks.
      IF ls_task-age > <ls_stop>-age.
        <ls_stop>-age = ls_task-age.
      ENDIF.
      IF ls_task-warehouse_order IS NOT INITIAL AND find( val = <ls_stop>-orders sub = ls_task-warehouse_order ) < 0.
        <ls_stop>-orders = COND #( WHEN <ls_stop>-orders IS INITIAL THEN ls_task-warehouse_order
                                   ELSE |{ <ls_stop>-orders }, { ls_task-warehouse_order }| ).
      ENDIF.
    ENDLOOP.

    LOOP AT result ASSIGNING <ls_stop>.
      SORT <ls_stop>-tasks BY product warehouse_order task.
    ENDLOOP.
    SORT result BY age DESCENDING tray.

  ENDMETHOD.

  METHOD label_split.

    DATA lv_quantity TYPE string.

    DATA(lv_scan) = condense( scan ).
    IF lv_scan IS INITIAL.
      result-error = `The label is empty.`.
      RETURN.
    ENDIF.
    IF find( val = lv_scan sub = `|` ) < 0.
      result-error = `This is no combined label - it needs product|batch|quantity.`.
      RETURN.
    ENDIF.

    SPLIT lv_scan AT `|` INTO result-product result-batch lv_quantity.
    result-product = to_upper( condense( result-product ) ).
    result-batch   = to_upper( condense( result-batch ) ).
    lv_quantity    = condense( lv_quantity ).

    IF result-product IS INITIAL.
      result-error = `The label holds no product.`.
      RETURN.
    ENDIF.
    IF lv_quantity IS INITIAL OR lv_quantity CN `0123456789.`.
      result-error = |The quantity "{ lv_quantity }" of the label is no number.|.
      RETURN.
    ENDIF.
    result-quantity = lv_quantity.
    IF result-quantity <= 0.
      result-error = `The label holds no quantity.`.
    ENDIF.

  ENDMETHOD.

  METHOD putaway_place.

    " a compartment that holds the product already
    LOOP AT trays INTO DATA(ls_tray) WHERE putaway_block = abap_false.
      IF lift IS NOT INITIAL AND ls_tray-lift <> lift.
        CONTINUE.
      ENDIF.
      DATA(lv_id) = compartment_of( bin          = ls_tray-bin
                                    product      = product
                                    compartments = compartments ).
      IF lv_id IS NOT INITIAL.
        result = VALUE #( bin = ls_tray-bin id = lv_id ).
        RETURN.
      ENDIF.
    ENDLOOP.

    " else the first free one
    LOOP AT trays INTO ls_tray WHERE putaway_block = abap_false.
      IF lift IS NOT INITIAL AND ls_tray-lift <> lift.
        CONTINUE.
      ENDIF.
      DATA(lt_free) = free_compartments( bin          = ls_tray-bin
                                         compartments = compartments
                                         stock        = stock ).
      IF lt_free IS NOT INITIAL.
        result = VALUE #( bin = ls_tray-bin id = lt_free[ 1 ]-id ).
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD free_compartments.

    LOOP AT compartments INTO DATA(ls_cmp) WHERE bin = bin AND product IS INITIAL AND locked = abap_false.
      IF holds_stock( compartment = ls_cmp
                      stock       = stock ) = abap_false.
        INSERT ls_cmp INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD ratings.

    LOOP AT trays INTO DATA(ls_tray).
      DATA(ls_rating) = VALUE ty_s_rating( bin    = ls_tray-bin
                                           lift   = ls_tray-lift
                                           height = ls_tray-height
                                           free   = lines( free_compartments( bin          = ls_tray-bin
                                                                              compartments = compartments
                                                                              stock        = stock ) ) ).
      ls_rating-weight_left = ls_tray-max_weight - ls_tray-weight.
      IF ls_tray-max_weight IS INITIAL.
        ls_rating-weight_left = 0.
      ENDIF.

      IF ls_tray-putaway_block = abap_true.
        ls_rating-reason = `Blocked for putaway`.
      ELSEIF ls_tray-height IS INITIAL.
        ls_rating-reason = `Its height is not maintained`.
      ELSEIF ls_tray-height < height.
        ls_rating-reason = |Too low: { ls_tray-height } mm for { height } mm|.
      ELSEIF ls_tray-max_weight IS NOT INITIAL AND ls_rating-weight_left < weight.
        ls_rating-reason = |Too heavy: { amount_text( amount = ls_rating-weight_left
                                                      unit   = ls_tray-weight_unit ) } left|.
      ELSEIF ls_rating-free = 0.
        ls_rating-reason = `No free compartment`.
      ELSE.
        ls_rating-fits   = abap_true.
        ls_rating-reason = |{ ls_rating-free } free compartment(s), { ls_tray-height - height } mm above the goods|.
      ENDIF.
      " what fits first; of those the one that gives the least height away
      ls_rating-rank = COND #( WHEN ls_rating-fits = abap_true
                               THEN ( ls_tray-height - height ) * 100 - ls_rating-free
                               ELSE 1000000 ).
      INSERT ls_rating INTO TABLE result.
    ENDLOOP.

    SORT result BY rank bin.

  ENDMETHOD.

  METHOD used_share.

    DATA lv_used TYPE i.

    LOOP AT compartments INTO DATA(ls_cmp) WHERE bin = bin.
      IF holds_stock( compartment = ls_cmp
                      stock       = stock ) = abap_true.
        lv_used = lv_used + ls_cmp-width * ls_cmp-depth.
      ENDIF.
    ENDLOOP.
    " goods on a tray without compartments use it all
    IF NOT line_exists( compartments[ bin = bin ] ) AND line_exists( stock[ bin = bin ] ).
      lv_used = c_columns * c_rows.
    ENDIF.

    result = lv_used.
    result = result / ( c_columns * c_rows ).
    IF result > 1.
      result = 1.
    ENDIF.

  ENDMETHOD.

  METHOD gives_room_away.

    result = xsdbool( tray-height > c_high AND share < c_little ).

  ENDMETHOD.

  METHOD side_items.

    DATA lv_y      TYPE i.
    DATA lv_x      TYPE i.
    DATA lv_height TYPE i.
    DATA lv_share  TYPE ty_share.

    DATA(lt_lift) = lifts( trays ).
    LOOP AT lt_lift INTO DATA(lv_lift).
      lv_x = ( sy-tabix - 1 ) * ( c_columns * c_cell + 400 ).
      lv_y = 0.
      LOOP AT trays INTO DATA(ls_tray) WHERE lift = lv_lift AND column = `01`.
        lv_height = COND #( WHEN ls_tray-height > 0 THEN ls_tray-height ELSE c_default_height ).
        lv_share  = used_share( bin          = ls_tray-bin
                                compartments = compartments
                                stock        = stock ).
        DATA(lv_waste) = gives_room_away( tray  = ls_tray
                                          share = lv_share ).
        INSERT VALUE #( key      = ls_tray-bin
                        x        = lv_x
                        y        = lv_y
                        width    = c_columns * c_cell
                        height   = lv_height
                        fill     = lv_share
                        dir      = z2ui5_cl_cci_floor_plan=>cs_dir-right
                        state    = COND #( WHEN lv_waste = abap_true THEN z2ui5_cl_cci_floor_plan=>cs_state-warning
                                           WHEN only_waste = abap_true THEN z2ui5_cl_cci_floor_plan=>cs_state-none
                                           ELSE z2ui5_cl_cci_floor_plan=>cs_state-success )
                        blocked  = xsdbool( ls_tray-putaway_block = abap_true OR ls_tray-removal_block = abap_true )
                        title    = |Tray { ls_tray-tray }|
                        info     = |{ zcerp_cl_ewm_rack_model=>percent_text( lv_share ) }, { lv_height } mm| )
               INTO TABLE result.
        " every tray takes its height and the 25 mm of its rails
        lv_y = lv_y + lv_height + 25.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD side_areas.

    DATA lv_y TYPE i.

    DATA(lt_lift) = lifts( trays ).
    LOOP AT lt_lift INTO DATA(lv_lift).
      DATA(lv_index) = sy-tabix.
      lv_y = 0.
      LOOP AT trays INTO DATA(ls_tray) WHERE lift = lv_lift AND column = `01`.
        lv_y = lv_y + COND i( WHEN ls_tray-height > 0 THEN ls_tray-height ELSE c_default_height ) + 25.
      ENDLOOP.
      INSERT VALUE #( key    = lv_lift
                      x      = ( lv_index - 1 ) * ( c_columns * c_cell + 400 ) - 40
                      y      = -160
                      width  = c_columns * c_cell + 80
                      height = lv_y + 200
                      title  = |Lift { lv_lift }| ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD orders.

    DATA lt_tray TYPE STANDARD TABLE OF string WITH EMPTY KEY.

    LOOP AT tasks INTO DATA(ls_task).
      DATA(lv_order) = COND string( WHEN ls_task-warehouse_order IS NOT INITIAL THEN ls_task-warehouse_order ELSE `-` ).
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_order>) WITH KEY warehouse_order = lv_order.
      IF sy-subrc <> 0.
        INSERT VALUE #( warehouse_order = lv_order
                        kind  = ls_task-kind ) INTO TABLE result ASSIGNING <ls_order>.
      ENDIF.
      <ls_order>-lines = <ls_order>-lines + 1.
      IF ls_task-age > <ls_order>-age.
        <ls_order>-age = ls_task-age.
      ENDIF.
      IF <ls_order>-kind <> ls_task-kind.
        <ls_order>-kind = `MIXED`.
      ENDIF.
      IF ls_task-lift IS NOT INITIAL AND find( val = <ls_order>-lifts sub = ls_task-lift ) < 0.
        <ls_order>-lifts = COND #( WHEN <ls_order>-lifts IS INITIAL THEN ls_task-lift
                                   ELSE |{ <ls_order>-lifts }, { ls_task-lift }| ).
      ENDIF.
    ENDLOOP.

    LOOP AT result ASSIGNING <ls_order>.
      CLEAR lt_tray.
      LOOP AT tasks INTO ls_task.
        IF ls_task-warehouse_order = <ls_order>-warehouse_order
           OR ( ls_task-warehouse_order IS INITIAL AND <ls_order>-warehouse_order = `-` ).
          INSERT ls_task-tray INTO TABLE lt_tray.
        ENDIF.
      ENDLOOP.
      SORT lt_tray.
      DELETE ADJACENT DUPLICATES FROM lt_tray.
      <ls_order>-trays = lines( lt_tray ).
    ENDLOOP.

    SORT result BY age DESCENDING warehouse_order.

  ENDMETHOD.

  METHOD lifts.

    LOOP AT trays INTO DATA(ls_tray).
      INSERT ls_tray-lift INTO TABLE result.
    ENDLOOP.
    SORT result.
    DELETE ADJACENT DUPLICATES FROM result.

  ENDMETHOD.

  METHOD template_apply.

    " the locked compartments stay
    LOOP AT compartments INTO DATA(ls_cmp) WHERE bin = bin AND locked = abap_true.
      INSERT ls_cmp INTO TABLE result.
    ENDLOOP.
    DATA(lt_locked) = result.

    LOOP AT template INTO DATA(ls_tpl).
      DATA(ls_new) = VALUE zcerp_if_ewm_lift_source=>ty_s_compartment( bin   = bin
                                                                       id    = ls_tpl-id
                                                                       x     = ls_tpl-x
                                                                       y     = ls_tpl-y
                                                                       width = ls_tpl-width
                                                                       depth = ls_tpl-depth ).
      DATA(lv_free) = abap_true.
      LOOP AT lt_locked INTO DATA(ls_locked).
        IF overlaps( a = ls_new
                     b = ls_locked ) = abap_true.
          lv_free = abap_false.
        ENDIF.
      ENDLOOP.
      " a place that is free under a name a locked compartment has: another name
      IF lv_free = abap_true AND line_exists( lt_locked[ id = ls_new-id ] ).
        ls_new-id = id_free( taken    = result
                             template = template ).
      ENDIF.
      IF lv_free = abap_true.
        " a compartment where one held a product before keeps it
        LOOP AT compartments INTO ls_cmp WHERE bin = bin AND x = ls_new-x AND y = ls_new-y AND locked = abap_false.
          ls_new-product = ls_cmp-product.
        ENDLOOP.
        INSERT ls_new INTO TABLE result.
      ENDIF.
    ENDLOOP.

    SORT result BY id.

  ENDMETHOD.

  METHOD id_free.

    DO c_rows TIMES.
      DATA(lv_row) = sy-index.
      DO c_columns TIMES.
        result = |{ substring( val = sy-abcde
                               off = lv_row - 1
                               len = 1 ) }{ sy-index WIDTH = 2 ALIGN = RIGHT PAD = `0` }|.
        IF NOT line_exists( taken[ id = result ] ) AND NOT line_exists( template[ id = result ] ).
          RETURN.
        ENDIF.
      ENDDO.
    ENDDO.
    CLEAR result.

  ENDMETHOD.

  METHOD layout_check.

    DATA lt_id TYPE STANDARD TABLE OF string WITH EMPTY KEY.

    LOOP AT compartments INTO DATA(ls_cmp).
      DATA(lv_index) = sy-tabix.
      IF ls_cmp-id IS INITIAL.
        result = `Every compartment needs a name.`.
        RETURN.
      ENDIF.
      IF line_exists( lt_id[ table_line = ls_cmp-id ] ).
        result = |The name { ls_cmp-id } is taken twice.|.
        RETURN.
      ENDIF.
      INSERT ls_cmp-id INTO TABLE lt_id.
      IF ls_cmp-width < 1 OR ls_cmp-depth < 1 OR ls_cmp-x < 0 OR ls_cmp-y < 0
         OR ls_cmp-x + ls_cmp-width > c_columns OR ls_cmp-y + ls_cmp-depth > c_rows.
        result = |Compartment { ls_cmp-id } does not lie on the tray.|.
        RETURN.
      ENDIF.
      LOOP AT compartments INTO DATA(ls_other) FROM lv_index + 1.
        IF overlaps( a = ls_cmp
                     b = ls_other ) = abap_true.
          result = |Compartments { ls_cmp-id } and { ls_other-id } overlap.|.
          RETURN.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD amount_text.

    DATA lv_text TYPE string.

    lv_text = |{ amount NUMBER = RAW }|.
    IF lv_text CS `.`.
      SHIFT lv_text RIGHT DELETING TRAILING `0`.
      SHIFT lv_text RIGHT DELETING TRAILING `.`.
      lv_text = condense( lv_text ).
    ENDIF.
    result = condense( |{ lv_text } { unit }| ).

  ENDMETHOD.

  METHOD overlaps.

    result = xsdbool( a-x < b-x + b-width AND b-x < a-x + a-width
                  AND a-y < b-y + b-depth AND b-y < a-y + a-depth ).

  ENDMETHOD.

  METHOD holds_stock.

    LOOP AT stock TRANSPORTING NO FIELDS WHERE bin = compartment-bin AND product = compartment-product AND quantity > 0.
      result = abap_true.
      RETURN.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
