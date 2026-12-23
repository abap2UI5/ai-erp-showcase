"! <p class="shorttext synchronized" lang="en">Warehouse monitor - key figures</p>
"!
"! Turns lanes, materials and handling units into what the monitor shows:
"! per lane the capacity for the material that lies in it, the fill level, the
"! share of old stock and whether the lane could be emptied into the others
"! of its material; per material the totals, the ABC and the XYZ class and
"! the safety stock; the stock by
"! product group, by age and by category; what is planned to come and to go;
"! and the figures for the whole storage.
"!
"! The class knows no screen and no database. It reads through
"! <em>zcerp_if_ewm_whm_source</em>, so the same figures come out of sample data, of
"! a test double and of a productive source.
CLASS zcerp_cl_ewm_whm_calc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES ty_number TYPE zcerp_if_ewm_whm_source=>ty_number.
    TYPES ty_amount TYPE zcerp_if_ewm_whm_source=>ty_amount.

    CONSTANTS:
      "! An empty lane has no material to size it by: it is counted with
      "! packages of this depth (m), this many on top of each other, of this
      "! volume (m3) - one row of stacks
      BEGIN OF cs_empty_lane,
        package_depth  TYPE ty_number VALUE '0.675',
        stack          TYPE i VALUE 5,
        package_volume TYPE ty_number VALUE '1.5',
      END OF cs_empty_lane.

    CONSTANTS:
      "! How high a stack may be when the material does not say: so many
      "! times the package's width, but never above the maximum (m)
      BEGIN OF cs_stack,
        factor        TYPE i VALUE 3,
        max_height    TYPE ty_number VALUE '4.5',
        "! the pallet a package stands on (m)
        pallet_height TYPE ty_number VALUE '0.15',
      END OF cs_stack.

    CONSTANTS:
      "! The ABC class by cumulated share of the sales
      BEGIN OF cs_abc,
        a_up_to TYPE ty_number VALUE '0.8',
        b_up_to TYPE ty_number VALUE '0.95',
      END OF cs_abc.

    CONSTANTS:
      "! The XYZ class by the coefficient of variation of the monthly demand
      "! (standard deviation / mean): X steady, Y fluctuating, Z sporadic.
      "! A material without any demand is Z.
      BEGIN OF cs_xyz,
        x_up_to TYPE ty_number VALUE '0.25',
        y_up_to TYPE ty_number VALUE '0.5',
        "! the months the demand is looked at
        months  TYPE i VALUE 12,
      END OF cs_xyz.

    CONSTANTS:
      "! The safety stock: factor * standard deviation of the monthly demand
      "! * square root of the lead time in months. The factor 1.65 is a
      "! service level of 95 %. A material without a lead time is counted
      "! with the default.
      BEGIN OF cs_safety,
        factor            TYPE ty_number VALUE '1.65',
        days_per_month    TYPE i VALUE 30,
        default_lead_days TYPE i VALUE 30,
      END OF cs_safety.

    CONSTANTS:
      "! The age classes of the stock, in days since the goods receipt:
      "! younger than the first, from each one on, and the keys of t_age
      BEGIN OF cs_age,
        days_1 TYPE i VALUE 60,
        days_2 TYPE i VALUE 90,
        days_3 TYPE i VALUE 180,
        key_0  TYPE string VALUE `0`,
        key_1  TYPE string VALUE `60`,
        key_2  TYPE string VALUE `90`,
        key_3  TYPE string VALUE `180`,
      END OF cs_age.

    "! A lane that is filled up to this share and could be emptied into the
    "! other lanes of its material is a quick win
    CONSTANTS c_quick_win_fill TYPE ty_number VALUE '0.25'.

    TYPES:
      "! What fits into a lane, for one material
      BEGIN OF ty_s_capacity,
        "! stacks next to each other
        across         TYPE i,
        "! stacks behind each other
        deep           TYPE i,
        "! packages on top of each other
        stack          TYPE i,
        packages       TYPE i,
        package_volume TYPE ty_number,
        volume         TYPE ty_number,
        "! the package is wider than the lane - it takes the neighbour too
        overwidth      TYPE abap_bool,
      END OF ty_s_capacity.

    TYPES BEGIN OF ty_s_lane.
    INCLUDE TYPE zcerp_if_ewm_whm_source=>ty_s_lane.
    TYPES:
      "! the material with the largest volume in the lane
      material       TYPE string,
      material_name  TYPE string,
      "! more than one material lies in the lane
      mixed          TYPE abap_bool,
      overwidth      TYPE abap_bool,
      "! the empty lane next door that the wide packages reach into
      takes          TYPE string,
      "! wide packages, and no single free lane next door: either none is
      "! free, or two are and somebody has to decide
      neighbour_open TYPE abap_bool,
      "! this empty lane is used up by the wide packages of that lane
      taken_by       TYPE string,
      capacity       TYPE ty_number,
      quantity       TYPE ty_number,
      value          TYPE ty_amount,
      hu_count       TYPE i,
      fill           TYPE ty_number,
      old_quantity   TYPE ty_number,
      old_share      TYPE ty_number,
      "! the last stock count was in the year of the key date
      counted        TYPE abap_bool,
      abc            TYPE string,
      "! lanes the material lies in
      mat_lanes      TYPE i,
      "! free capacity in all lanes of the material
      mat_unused     TYPE ty_number,
      "! the material lies in this lane only
      single_lane    TYPE abap_bool,
      "! the stock of the lane fits into the other lanes of its material
      compress       TYPE abap_bool,
      quick_win      TYPE abap_bool,
      "! goods receipt of the oldest handling unit; initial when none has one
      oldest         TYPE d,
      "! mean age of the handling units with a goods receipt date, in days
      avg_age        TYPE i,
      "! warehouse tasks from or to the lane that are not confirmed yet
      open_tasks     TYPE i,
    END OF ty_s_lane.
    TYPES ty_t_lane TYPE STANDARD TABLE OF ty_s_lane WITH EMPTY KEY.

    TYPES:
      "! Mean, standard deviation and coefficient of variation of a demand
      BEGIN OF ty_s_variation,
        mean      TYPE ty_number,
        deviation TYPE ty_number,
        variation TYPE ty_number,
      END OF ty_s_variation.
    TYPES ty_t_number TYPE STANDARD TABLE OF ty_number WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_material,
        material     TYPE string,
        name         TYPE string,
        prodgroup    TYPE string,
        abc          TYPE string,
        "! X, Y or Z by the fluctuation of the monthly demand
        xyz          TYPE string,
        "! both classes together, e.g. AX
        abc_xyz      TYPE string,
        "! mean demand per month, cubic metres
        demand_avg   TYPE ty_number,
        "! standard deviation of the monthly demand
        demand_dev   TYPE ty_number,
        "! coefficient of variation of the monthly demand
        variation    TYPE ty_number,
        "! replenishment lead time the safety stock is counted with
        lead_days    TYPE i,
        "! the lead time is the default, not the material's
        lead_default TYPE abap_bool,
        "! safety stock, cubic metres
        safety       TYPE ty_number,
        "! the stock lies below the safety stock
        below_safety TYPE abap_bool,
        "! packages on top of each other, given or worked out
        stack        TYPE i,
        "! the stack height was given, not worked out
        stack_given  TYPE abap_bool,
        lanes        TYPE i,
        capacity     TYPE ty_number,
        quantity     TYPE ty_number,
        value        TYPE ty_amount,
        unused       TYPE ty_number,
        free_share   TYPE ty_number,
        old_quantity TYPE ty_number,
      END OF ty_s_material.
    TYPES ty_t_material TYPE STANDARD TABLE OF ty_s_material WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_total,
        "! cubic metres in active lanes
        quantity       TYPE ty_number,
        value          TYPE ty_amount,
        currency       TYPE string,
        "! what the active lanes hold with the materials that lie in them
        capacity       TYPE ty_number,
        fill           TYPE ty_number,
        "! capacity of the active lanes that are empty
        free_capacity  TYPE ty_number,
        lanes          TYPE i,
        lanes_used     TYPE i,
        lanes_free     TYPE i,
        lanes_inactive TYPE i,
        "! empty, but used up by the wide packages next door
        lanes_taken    TYPE i,
        "! lanes with more than one material
        lanes_mixed    TYPE i,
        "! active lanes counted in the year of the key date
        lanes_counted  TYPE i,
        "! mean fill level of the lanes that hold stock
        fill_used      TYPE ty_number,
        old_quantity   TYPE ty_number,
        old_share      TYPE ty_number,
        materials      TYPE i,
        quick_wins     TYPE i,
        "! materials whose stock lies below their safety stock
        below_safety   TYPE i,
        "! metres of the depth of the active lanes their stock takes, and
        "! the metres left - the fill level laid along the lane
        length_used    TYPE ty_number,
        length_free    TYPE ty_number,
        "! warehouse tasks not confirmed yet, and the lanes they touch
        open_tasks     TYPE i,
        lanes_tasks    TYPE i,
      END OF ty_s_total.

    TYPES:
      "! One line of a breakdown of the stock: by product group, by age, by
      "! ABC class or by category
      BEGIN OF ty_s_stat,
        key      TYPE string,
        "! materials (ABC) or handling units (category)
        count    TYPE i,
        quantity TYPE ty_number,
        "! of the whole stock
        share    TYPE ty_number,
      END OF ty_s_stat.
    TYPES ty_t_stat TYPE STANDARD TABLE OF ty_s_stat WITH EMPTY KEY.

    TYPES:
      "! What is planned within so many days from the key date
      BEGIN OF ty_s_plan,
        days         TYPE i,
        quantity_in  TYPE ty_number,
        quantity_out TYPE ty_number,
        net          TYPE ty_number,
      END OF ty_s_plan.
    TYPES ty_t_plan TYPE STANDARD TABLE OF ty_s_plan WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_hu,
        hu            TYPE string,
        material      TYPE string,
        material_name TYPE string,
        gr_date       TYPE d,
        "! days since the goods receipt
        age           TYPE i,
        volume        TYPE ty_number,
        value         TYPE ty_amount,
        category      TYPE string,
        old           TYPE abap_bool,
        "! where it stands in the lane: 1 is at the back
        seq           TYPE i,
      END OF ty_s_hu.
    TYPES ty_t_hu TYPE STANDARD TABLE OF ty_s_hu WITH EMPTY KEY.

    DATA t_lane     TYPE ty_t_lane READ-ONLY.
    DATA t_material TYPE ty_t_material READ-ONLY.
    DATA s_total    TYPE ty_s_total READ-ONLY.
    "! stock by product group, largest first
    DATA t_group    TYPE ty_t_stat READ-ONLY.
    "! stock by age class, youngest first - the keys are in cs_age
    DATA t_age      TYPE ty_t_stat READ-ONLY.
    "! materials and stock by ABC class
    DATA t_abc      TYPE ty_t_stat READ-ONLY.
    "! materials and stock by XYZ class
    DATA t_xyz      TYPE ty_t_stat READ-ONLY.
    "! stock that is not normal stock, by zcerp_if_ewm_whm_source=>cs_category
    DATA t_special  TYPE ty_t_stat READ-ONLY.
    "! planned movements within 1, 3 and 7 days
    DATA t_plan     TYPE ty_t_plan READ-ONLY.

    METHODS constructor
      IMPORTING
        source TYPE REF TO zcerp_if_ewm_whm_source.

    "! Reads the source and fills the tables and s_total.
    "!
    "! @parameter key_date | the day the age of the stock is counted to
    "! @parameter old_days | stock older than this many days is old stock
    METHODS run
      IMPORTING
        key_date TYPE d
        old_days TYPE i.

    "! The handling units of one lane, oldest first, as of the last run( ).
    METHODS hus
      IMPORTING
        lane          TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_hu.

    "! What fits into a lane when it holds this material.
    CLASS-METHODS capacity
      IMPORTING
        lane          TYPE zcerp_if_ewm_whm_source=>ty_s_lane
        material      TYPE zcerp_if_ewm_whm_source=>ty_s_material
      RETURNING
        VALUE(result) TYPE ty_s_capacity.

    "! The capacity an empty lane is counted with, in cubic metres.
    CLASS-METHODS capacity_empty
      IMPORTING
        lane          TYPE zcerp_if_ewm_whm_source=>ty_s_lane
      RETURNING
        VALUE(result) TYPE ty_number.

    "! Mean, standard deviation (of the population) and coefficient of
    "! variation of a series of quantities - the months of a demand.
    CLASS-METHODS variation_of
      IMPORTING
        quantities    TYPE ty_t_number
      RETURNING
        VALUE(result) TYPE ty_s_variation.

    "! The XYZ class of a demand by its coefficient of variation.
    CLASS-METHODS xyz_of
      IMPORTING
        demand        TYPE ty_s_variation
      RETURNING
        VALUE(result) TYPE string.

    "! The safety stock of a demand for a lead time in days, cubic metres.
    CLASS-METHODS safety_of
      IMPORTING
        demand        TYPE ty_s_variation
        lead_days     TYPE i
      RETURNING
        VALUE(result) TYPE ty_number.

    "! The months of the demand that are looked at: the cs_xyz-months full
    "! months before the month of the key date, as YYYYMM, oldest first.
    CLASS-METHODS periods_of
      IMPORTING
        key_date      TYPE d
      RETURNING
        VALUE(result) TYPE string_table.

    "! How many packages of a material go on top of each other: what the
    "! material says, else worked out from its size.
    CLASS-METHODS stack_of
      IMPORTING
        material      TYPE zcerp_if_ewm_whm_source=>ty_s_material
      RETURNING
        VALUE(result) TYPE i.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES ty_t_stock TYPE SORTED TABLE OF zcerp_if_ewm_whm_source=>ty_s_stock WITH NON-UNIQUE KEY lane.

    DATA mo_source   TYPE REF TO zcerp_if_ewm_whm_source.
    DATA mv_key_date TYPE d.
    DATA mv_old_days TYPE i.

    METHODS lanes_read
      IMPORTING
        it_material TYPE zcerp_if_ewm_whm_source=>ty_t_material.
    METHODS neighbours_take.
    METHODS adjacent
      IMPORTING
        a             TYPE ty_s_lane
        b             TYPE ty_s_lane
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS materials_sum
      IMPORTING
        it_material TYPE zcerp_if_ewm_whm_source=>ty_t_material.
    METHODS abc_classify
      IMPORTING
        it_material TYPE zcerp_if_ewm_whm_source=>ty_t_material.
    METHODS xyz_classify
      IMPORTING
        it_material TYPE zcerp_if_ewm_whm_source=>ty_t_material.
    METHODS lanes_rate.
    METHODS total_sum.
    METHODS stats_sum.
    METHODS plan_sum.
    METHODS stat_add
      IMPORTING
        key      TYPE string
        quantity TYPE ty_number
        count    TYPE i DEFAULT 0
      CHANGING
        stats    TYPE ty_t_stat.
    METHODS age_key
      IMPORTING
        age           TYPE i
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_whm_calc IMPLEMENTATION.

  METHOD constructor.

    mo_source = source.

  ENDMETHOD.

  METHOD run.

    mv_key_date = key_date.
    mv_old_days = old_days.

    DATA(lt_material) = mo_source->read_materials( ).

    lanes_read( lt_material ).
    neighbours_take( ).
    materials_sum( lt_material ).
    abc_classify( lt_material ).
    xyz_classify( lt_material ).
    lanes_rate( ).
    total_sum( ).
    stats_sum( ).
    plan_sum( ).

  ENDMETHOD.

  METHOD lanes_read.

    TYPES:
      BEGIN OF ty_s_sum,
        material TYPE string,
        volume   TYPE ty_number,
      END OF ty_s_sum.
    DATA lt_sum TYPE STANDARD TABLE OF ty_s_sum WITH EMPTY KEY.
    DATA lt_stock TYPE ty_t_stock.

    lt_stock = mo_source->read_stock( ).

    CLEAR t_lane.
    CLEAR t_age.
    CLEAR t_special.

    " every age class is there, also the one nothing falls into
    t_age = VALUE #( ( key = cs_age-key_0 )
                     ( key = cs_age-key_1 )
                     ( key = cs_age-key_2 )
                     ( key = cs_age-key_3 ) ).

    DATA(lt_activity) = mo_source->read_activity( ).

    LOOP AT mo_source->read_lanes( ) INTO DATA(ls_source).

      DATA(ls_lane) = CORRESPONDING ty_s_lane( ls_source ).
      ls_lane-open_tasks = VALUE #( lt_activity[ lane = ls_source-lane ]-open_tasks OPTIONAL ).
      DATA(lv_age_sum)   = 0.
      DATA(lv_age_count) = 0.
      ls_lane-counted = xsdbool( ls_source-last_count IS NOT INITIAL
                             AND ls_source-last_count(4) = mv_key_date(4) ).

      CLEAR lt_sum.
      LOOP AT lt_stock INTO DATA(ls_stock) WHERE lane = ls_source-lane.

        " a handling unit without a goods receipt date is not old - it is a
        " gap in the data, and the data quality check names it
        DATA(lv_age) = COND i( WHEN ls_stock-gr_date IS NOT INITIAL THEN mv_key_date - ls_stock-gr_date ).
        IF ls_stock-gr_date IS NOT INITIAL.
          lv_age_sum   = lv_age_sum + lv_age.
          lv_age_count = lv_age_count + 1.
          IF ls_lane-oldest IS INITIAL OR ls_stock-gr_date < ls_lane-oldest.
            ls_lane-oldest = ls_stock-gr_date.
          ENDIF.
        ENDIF.

        ls_lane-hu_count = ls_lane-hu_count + 1.
        ls_lane-quantity = ls_lane-quantity + ls_stock-volume.
        ls_lane-value    = ls_lane-value + ls_stock-value.
        IF lv_age > mv_old_days.
          ls_lane-old_quantity = ls_lane-old_quantity + ls_stock-volume.
        ENDIF.

        ASSIGN lt_sum[ material = ls_stock-material ] TO FIELD-SYMBOL(<sum>).
        IF sy-subrc <> 0.
          INSERT VALUE #( material = ls_stock-material ) INTO TABLE lt_sum ASSIGNING <sum>.
        ENDIF.
        <sum>-volume = <sum>-volume + ls_stock-volume.

        stat_add( EXPORTING key      = age_key( lv_age )
                            quantity = ls_stock-volume
                            count    = 1
                  CHANGING  stats    = t_age ).
        IF ls_stock-category <> zcerp_if_ewm_whm_source=>cs_category-normal.
          stat_add( EXPORTING key      = ls_stock-category
                              quantity = ls_stock-volume
                              count    = 1
                    CHANGING  stats    = t_special ).
        ENDIF.

      ENDLOOP.

      " the lane is sized by the material that takes most of it
      SORT lt_sum BY volume DESCENDING material ASCENDING.
      ls_lane-material = VALUE #( lt_sum[ 1 ]-material OPTIONAL ).
      ls_lane-mixed    = xsdbool( lines( lt_sum ) > 1 ).

      DATA(ls_material) = VALUE #( it_material[ material = ls_lane-material ] OPTIONAL ).
      ls_lane-material_name = ls_material-name.

      IF ls_lane-inactive = abap_true.
        ls_lane-capacity = 0.
      ELSEIF ls_material IS INITIAL.
        ls_lane-capacity = capacity_empty( ls_source ).
      ELSE.
        DATA(ls_capacity) = capacity( lane     = ls_source
                                      material = ls_material ).
        ls_lane-capacity  = ls_capacity-volume.
        ls_lane-overwidth = ls_capacity-overwidth.
      ENDIF.

      IF ls_lane-capacity > 0.
        ls_lane-fill = ls_lane-quantity / ls_lane-capacity.
      ENDIF.
      IF ls_lane-quantity > 0.
        ls_lane-old_share = ls_lane-old_quantity / ls_lane-quantity.
      ENDIF.
      IF lv_age_count > 0.
        ls_lane-avg_age = lv_age_sum / lv_age_count.
      ENDIF.

      INSERT ls_lane INTO TABLE t_lane.

    ENDLOOP.

  ENDMETHOD.

  METHOD neighbours_take.

    " Packages that are wider than their lane reach into the lane next door.
    " When exactly one neighbour is empty, it is used up: no capacity, and
    " not free. With none, or with two, the lane is flagged instead - nobody
    " but the people on the floor can say where the packages stick out.
    DATA lt_free TYPE string_table.

    LOOP AT t_lane ASSIGNING FIELD-SYMBOL(<lane>) WHERE overwidth = abap_true.

      CLEAR lt_free.
      LOOP AT t_lane INTO DATA(ls_other)
           WHERE area = <lane>-area AND lane <> <lane>-lane
             AND inactive = abap_false AND hu_count = 0 AND taken_by IS INITIAL.
        IF adjacent( a = <lane>
                     b = ls_other ) = abap_true.
          INSERT ls_other-lane INTO TABLE lt_free.
        ENDIF.
      ENDLOOP.

      IF lines( lt_free ) <> 1.
        <lane>-neighbour_open = abap_true.
        CONTINUE.
      ENDIF.

      <lane>-takes = lt_free[ 1 ].
      ASSIGN t_lane[ lane = <lane>-takes ] TO FIELD-SYMBOL(<taken>).
      IF sy-subrc = 0.
        <taken>-taken_by = <lane>-lane.
        <taken>-capacity = 0.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD adjacent.

    " side by side: the same position and length along the lane, and not
    " further apart than a lane and a half
    IF a-y = b-y AND a-height = b-height.
      result = xsdbool( abs( a-x - b-x ) <= nmax( val1 = a-width
                                                  val2 = b-width ) * '1.5' ).
    ELSEIF a-x = b-x AND a-width = b-width.
      result = xsdbool( abs( a-y - b-y ) <= nmax( val1 = a-height
                                                  val2 = b-height ) * '1.5' ).
    ENDIF.

  ENDMETHOD.

  METHOD materials_sum.

    CLEAR t_material.
    LOOP AT t_lane INTO DATA(ls_lane) WHERE material IS NOT INITIAL AND inactive = abap_false.

      ASSIGN t_material[ material = ls_lane-material ] TO FIELD-SYMBOL(<material>).
      IF sy-subrc <> 0.
        DATA(ls_source) = VALUE #( it_material[ material = ls_lane-material ] OPTIONAL ).
        INSERT VALUE #( material    = ls_lane-material
                        name        = ls_source-name
                        prodgroup   = ls_source-prodgroup
                        stack       = stack_of( ls_source )
                        stack_given = xsdbool( ls_source-stack > 0 ) )
               INTO TABLE t_material ASSIGNING <material>.
      ENDIF.

      <material>-lanes        = <material>-lanes + 1.
      <material>-capacity     = <material>-capacity + ls_lane-capacity.
      <material>-quantity     = <material>-quantity + ls_lane-quantity.
      <material>-value        = <material>-value + ls_lane-value.
      <material>-old_quantity = <material>-old_quantity + ls_lane-old_quantity.

    ENDLOOP.

    LOOP AT t_material ASSIGNING <material>.
      <material>-unused = <material>-capacity - <material>-quantity.
      IF <material>-capacity > 0.
        <material>-free_share = <material>-unused / <material>-capacity.
      ENDIF.
    ENDLOOP.

    SORT t_material BY quantity DESCENDING material ASCENDING.

  ENDMETHOD.

  METHOD abc_classify.

    " the materials by sales, largest first: A carries the first 80 % of the
    " sales, B the next 15 %, C the rest - and whatever was not sold at all
    DATA(lt_sales) = it_material.
    SORT lt_sales BY sales DESCENDING material ASCENDING.

    DATA(lv_total) = REDUCE ty_number( INIT sum = CONV ty_number( 0 )
                                       FOR ls_row IN lt_sales
                                       NEXT sum = sum + ls_row-sales ).
    DATA lv_running TYPE ty_number.

    LOOP AT lt_sales INTO DATA(ls_sales).

      lv_running = lv_running + ls_sales-sales.

      DATA(lv_class) = `C`.
      IF lv_total > 0 AND ls_sales-sales > 0.
        DATA(lv_share) = CONV ty_number( lv_running / lv_total ).
        IF lv_share <= cs_abc-a_up_to.
          lv_class = `A`.
        ELSEIF lv_share <= cs_abc-b_up_to.
          lv_class = `B`.
        ENDIF.
      ENDIF.

      ASSIGN t_material[ material = ls_sales-material ] TO FIELD-SYMBOL(<material>).
      IF sy-subrc = 0.
        <material>-abc = lv_class.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD xyz_classify.

    " the demand of every material month by month - a month without a row
    " counts with 0 - and from it the class and the safety stock
    DATA(lt_demand) = mo_source->read_demand( ).
    DATA(lt_period) = periods_of( mv_key_date ).
    DATA lt_quantity TYPE ty_t_number.

    LOOP AT t_material ASSIGNING FIELD-SYMBOL(<material>).

      CLEAR lt_quantity.
      LOOP AT lt_period INTO DATA(lv_period).
        DATA(lv_quantity) = REDUCE ty_number( INIT sum = CONV ty_number( 0 )
                                              FOR ls_demand IN lt_demand
                                              WHERE ( material = <material>-material AND period = lv_period )
                                              NEXT sum = sum + ls_demand-quantity ).
        INSERT lv_quantity INTO TABLE lt_quantity.
      ENDLOOP.

      DATA(ls_variation) = variation_of( lt_quantity ).
      <material>-demand_avg = ls_variation-mean.
      <material>-demand_dev = ls_variation-deviation.
      <material>-variation  = ls_variation-variation.
      <material>-xyz        = xyz_of( ls_variation ).
      <material>-abc_xyz    = |{ <material>-abc }{ <material>-xyz }|.

      <material>-lead_days = VALUE #( it_material[ material = <material>-material ]-lead_days OPTIONAL ).
      IF <material>-lead_days <= 0.
        <material>-lead_days    = cs_safety-default_lead_days.
        <material>-lead_default = abap_true.
      ENDIF.
      <material>-safety       = safety_of( demand    = ls_variation
                                           lead_days = <material>-lead_days ).
      <material>-below_safety = xsdbool( <material>-safety > 0 AND <material>-quantity < <material>-safety ).

    ENDLOOP.

  ENDMETHOD.

  METHOD variation_of.

    DATA lv_sum TYPE f.
    DATA lv_square TYPE f.

    DATA(lv_count) = lines( quantities ).
    IF lv_count = 0.
      RETURN.
    ENDIF.

    LOOP AT quantities INTO DATA(lv_quantity).
      lv_sum = lv_sum + lv_quantity.
    ENDLOOP.
    DATA(lv_mean) = lv_sum / lv_count.

    LOOP AT quantities INTO lv_quantity.
      lv_square = lv_square + ( lv_quantity - lv_mean ) * ( lv_quantity - lv_mean ).
    ENDLOOP.

    result-mean      = lv_mean.
    result-deviation = sqrt( lv_square / lv_count ).
    IF lv_mean > 0.
      result-variation = sqrt( lv_square / lv_count ) / lv_mean.
    ENDIF.

  ENDMETHOD.

  METHOD xyz_of.

    IF demand-mean <= 0.
      result = `Z`.
    ELSEIF demand-variation <= cs_xyz-x_up_to.
      result = `X`.
    ELSEIF demand-variation <= cs_xyz-y_up_to.
      result = `Y`.
    ELSE.
      result = `Z`.
    ENDIF.

  ENDMETHOD.

  METHOD safety_of.

    IF lead_days <= 0 OR demand-deviation <= 0.
      RETURN.
    ENDIF.

    DATA(lv_months) = CONV f( lead_days ) / cs_safety-days_per_month.
    result = cs_safety-factor * demand-deviation * sqrt( lv_months ).

  ENDMETHOD.

  METHOD periods_of.

    " the first day of the month of the key date, then back month by month
    DATA lv_day TYPE d.

    lv_day = key_date.
    lv_day+6(2) = `01`.

    DO cs_xyz-months TIMES.
      lv_day = lv_day - 1.
      lv_day+6(2) = `01`.
      INSERT CONV string( lv_day(6) ) INTO result INDEX 1.
    ENDDO.

  ENDMETHOD.

  METHOD lanes_rate.

    LOOP AT t_lane ASSIGNING FIELD-SYMBOL(<lane>) WHERE material IS NOT INITIAL AND inactive = abap_false.

      DATA(ls_material) = VALUE #( t_material[ material = <lane>-material ] OPTIONAL ).

      <lane>-abc         = ls_material-abc.
      <lane>-mat_lanes   = ls_material-lanes.
      <lane>-mat_unused  = ls_material-unused.
      <lane>-single_lane = xsdbool( ls_material-lanes = 1 ).

      " what is free in the OTHER lanes of the material: all that is free,
      " less what is free in this one
      DATA(lv_free_elsewhere) = CONV ty_number( ls_material-unused - ( <lane>-capacity - <lane>-quantity ) ).

      <lane>-compress  = xsdbool( ls_material-lanes > 1 AND <lane>-quantity < lv_free_elsewhere ).
      <lane>-quick_win = xsdbool( <lane>-compress = abap_true AND <lane>-fill <= c_quick_win_fill ).

    ENDLOOP.

  ENDMETHOD.

  METHOD total_sum.

    DATA lv_fill_sum TYPE ty_number.
    DATA lv_depth TYPE ty_number.
    DATA lv_used TYPE ty_number.

    CLEAR s_total.
    s_total-lanes     = lines( t_lane ).
    s_total-materials = lines( t_material ).
    s_total-currency  = mo_source->read_currency( ).

    LOOP AT t_lane INTO DATA(ls_lane).

      IF ls_lane-inactive = abap_true.
        s_total-lanes_inactive = s_total-lanes_inactive + 1.
        CONTINUE.
      ENDIF.

      s_total-capacity     = s_total-capacity + ls_lane-capacity.
      s_total-quantity     = s_total-quantity + ls_lane-quantity.
      s_total-value        = s_total-value + ls_lane-value.
      s_total-old_quantity = s_total-old_quantity + ls_lane-old_quantity.

      IF ls_lane-taken_by IS NOT INITIAL.
        s_total-lanes_taken = s_total-lanes_taken + 1.
      ELSEIF ls_lane-hu_count = 0.
        s_total-lanes_free    = s_total-lanes_free + 1.
        s_total-free_capacity = s_total-free_capacity + ls_lane-capacity.
      ELSE.
        s_total-lanes_used = s_total-lanes_used + 1.
        lv_fill_sum        = lv_fill_sum + ls_lane-fill.
      ENDIF.

      IF ls_lane-mixed = abap_true.
        s_total-lanes_mixed = s_total-lanes_mixed + 1.
      ENDIF.
      IF ls_lane-counted = abap_true.
        s_total-lanes_counted = s_total-lanes_counted + 1.
      ENDIF.
      IF ls_lane-quick_win = abap_true.
        s_total-quick_wins = s_total-quick_wins + 1.
      ENDIF.
      IF ls_lane-open_tasks > 0.
        s_total-open_tasks  = s_total-open_tasks + ls_lane-open_tasks.
        s_total-lanes_tasks = s_total-lanes_tasks + 1.
      ENDIF.

      " the depth of a lane is its longer side; a lane without capacity
      " has no length to fill
      IF ls_lane-capacity > 0.
        lv_depth = nmax( val1 = ls_lane-width
                         val2 = ls_lane-height ).
        lv_used  = lv_depth * nmin( val1 = ls_lane-fill
                                    val2 = 1 ).
        s_total-length_used = s_total-length_used + lv_used.
        s_total-length_free = s_total-length_free + lv_depth - lv_used.
      ENDIF.

    ENDLOOP.

    s_total-below_safety = REDUCE i( INIT n = 0
                                     FOR ls_material IN t_material
                                     WHERE ( below_safety = abap_true )
                                     NEXT n = n + 1 ).

    IF s_total-capacity > 0.
      s_total-fill = s_total-quantity / s_total-capacity.
    ENDIF.
    IF s_total-lanes_used > 0.
      s_total-fill_used = lv_fill_sum / s_total-lanes_used.
    ENDIF.
    IF s_total-quantity > 0.
      s_total-old_share = s_total-old_quantity / s_total-quantity.
    ENDIF.

  ENDMETHOD.

  METHOD stats_sum.

    CLEAR t_group.
    CLEAR t_abc.
    CLEAR t_xyz.

    " A, B and C are there even when no material is in the class - X, Y
    " and Z too
    t_abc = VALUE #( ( key = `A` )
                     ( key = `B` )
                     ( key = `C` ) ).
    t_xyz = VALUE #( ( key = `X` )
                     ( key = `Y` )
                     ( key = `Z` ) ).

    LOOP AT t_material INTO DATA(ls_material).
      stat_add( EXPORTING key      = ls_material-prodgroup
                          quantity = ls_material-quantity
                          count    = 1
                CHANGING  stats    = t_group ).
      stat_add( EXPORTING key      = ls_material-abc
                          quantity = ls_material-quantity
                          count    = 1
                CHANGING  stats    = t_abc ).
      stat_add( EXPORTING key      = ls_material-xyz
                          quantity = ls_material-quantity
                          count    = 1
                CHANGING  stats    = t_xyz ).
    ENDLOOP.

    SORT t_group BY quantity DESCENDING key ASCENDING.
    SORT t_special BY quantity DESCENDING key ASCENDING.

    " the shares: of everything that was read, also what lies in a lane
    " that is not active
    DATA(lv_all) = REDUCE ty_number( INIT sum = CONV ty_number( 0 )
                                     FOR ls_age IN t_age
                                     NEXT sum = sum + ls_age-quantity ).
    IF lv_all <= 0.
      RETURN.
    ENDIF.

    LOOP AT t_group ASSIGNING FIELD-SYMBOL(<stat>).
      <stat>-share = <stat>-quantity / lv_all.
    ENDLOOP.
    LOOP AT t_age ASSIGNING <stat>.
      <stat>-share = <stat>-quantity / lv_all.
    ENDLOOP.
    LOOP AT t_abc ASSIGNING <stat>.
      <stat>-share = <stat>-quantity / lv_all.
    ENDLOOP.
    LOOP AT t_xyz ASSIGNING <stat>.
      <stat>-share = <stat>-quantity / lv_all.
    ENDLOOP.
    LOOP AT t_special ASSIGNING <stat>.
      <stat>-share = <stat>-quantity / lv_all.
    ENDLOOP.

  ENDMETHOD.

  METHOD plan_sum.

    " today and tomorrow, the next three days, the next week
    t_plan = VALUE #( ( days = 1 )
                      ( days = 3 )
                      ( days = 7 ) ).

    LOOP AT mo_source->read_plan( ) INTO DATA(ls_plan) WHERE plan_date >= mv_key_date.

      DATA(lv_days) = CONV i( ls_plan-plan_date - mv_key_date ).

      LOOP AT t_plan ASSIGNING FIELD-SYMBOL(<plan>) WHERE days >= lv_days.
        IF ls_plan-direction = zcerp_if_ewm_whm_source=>cs_direction-in.
          <plan>-quantity_in = <plan>-quantity_in + ls_plan-volume.
        ELSE.
          <plan>-quantity_out = <plan>-quantity_out + ls_plan-volume.
        ENDIF.
        <plan>-net = <plan>-quantity_in - <plan>-quantity_out.
      ENDLOOP.

    ENDLOOP.

  ENDMETHOD.

  METHOD stat_add.

    ASSIGN stats[ key = key ] TO FIELD-SYMBOL(<stat>).
    IF sy-subrc <> 0.
      INSERT VALUE #( key = key ) INTO TABLE stats ASSIGNING <stat>.
    ENDIF.

    <stat>-quantity = <stat>-quantity + quantity.
    <stat>-count    = <stat>-count + count.

  ENDMETHOD.

  METHOD age_key.

    result = COND #( WHEN age >= cs_age-days_3 THEN cs_age-key_3
                     WHEN age >= cs_age-days_2 THEN cs_age-key_2
                     WHEN age >= cs_age-days_1 THEN cs_age-key_1
                     ELSE cs_age-key_0 ).

  ENDMETHOD.

  METHOD hus.

    DATA(lt_material) = mo_source->read_materials( ).

    LOOP AT mo_source->read_stock( ) INTO DATA(ls_stock) WHERE lane = lane.

      DATA(lv_age) = COND i( WHEN ls_stock-gr_date IS NOT INITIAL THEN mv_key_date - ls_stock-gr_date ).

      INSERT VALUE #( hu            = ls_stock-hu
                      material      = ls_stock-material
                      material_name = VALUE #( lt_material[ material = ls_stock-material ]-name OPTIONAL )
                      gr_date       = ls_stock-gr_date
                      age           = lv_age
                      volume        = ls_stock-volume
                      value         = ls_stock-value
                      category      = ls_stock-category
                      old           = xsdbool( lv_age > mv_old_days )
                      seq           = ls_stock-seq )
             INTO TABLE result.

    ENDLOOP.

    SORT result BY gr_date ASCENDING hu ASCENDING.

  ENDMETHOD.

  METHOD capacity.

    IF material-length_mm <= 0 OR material-width_mm <= 0 OR material-pieces <= 0.
      RETURN.
    ENDIF.

    " the longer side of the rectangle is the depth of the lane
    DATA(lv_width) = CONV decfloat34( nmin( val1 = lane-width
                                            val2 = lane-height ) ).
    DATA(lv_depth) = CONV decfloat34( nmax( val1 = lane-width
                                            val2 = lane-height ) ).

    result-across = floor( lv_width * 1000 / material-length_mm ).
    IF result-across = 0.
      " it does not fit, and it is stored there all the same: one stack
      " that reaches into the next lane
      result-overwidth = abap_true.
      result-across    = 1.
    ENDIF.

    result-deep  = floor( lv_depth * 1000 / material-width_mm ).
    result-stack = stack_of( material ).

    result-package_volume = CONV decfloat34( material-length_mm ) / 1000
                            * material-width_mm / 1000
                            * material-thickness / 1000
                            * material-pieces.

    result-packages = result-across * result-deep * result-stack.
    result-volume   = result-packages * result-package_volume.

  ENDMETHOD.

  METHOD capacity_empty.

    DATA(lv_depth) = CONV decfloat34( nmax( val1 = lane-width
                                            val2 = lane-height ) ).
    DATA(lv_deep)  = CONV i( floor( lv_depth / cs_empty_lane-package_depth ) ).

    result = lv_deep * cs_empty_lane-stack * cs_empty_lane-package_volume.

  ENDMETHOD.

  METHOD stack_of.

    IF material-stack > 0.
      result = material-stack.
      RETURN.
    ENDIF.
    IF material-pieces <= 0 OR material-width_mm <= 0.
      RETURN.
    ENDIF.

    DATA(lv_package_height) = CONV decfloat34( material-thickness * material-pieces ) / 1000 + cs_stack-pallet_height.
    DATA(lv_stack_height)   = round( val = nmin( val1 = CONV decfloat34( material-width_mm ) * cs_stack-factor / 1000
                                                 val2 = CONV decfloat34( cs_stack-max_height ) )
                                     dec = 1 ).

    result = ceil( lv_stack_height / lv_package_height ).

  ENDMETHOD.

ENDCLASS.
