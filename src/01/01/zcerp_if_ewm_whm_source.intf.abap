"! <p class="shorttext synchronized" lang="en">Warehouse monitor - data source</p>
"!
"! What the monitor needs to know about a block storage, and nothing about
"! where it comes from. <em>zcerp_cl_ewm_whm_live_source</em> reads the lanes
"! from its own list and the stock from the warehouse system through
"! business-api - with <em>?source=demo</em> from its mock; the unit tests
"! hand in sources of their own.
INTERFACE zcerp_if_ewm_whm_source
  PUBLIC .

  "! A length in metres, a volume in cubic metres or a share from 0 to 1
  TYPES ty_number TYPE p LENGTH 12 DECIMALS 3.
  "! An amount of money
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  CONSTANTS:
    "! Values of ty_s_stock-category: stock that is not sold as it is
    BEGIN OF cs_category,
      normal  TYPE string VALUE ``,
      "! what is left of a package that was opened
      remnant TYPE string VALUE `R`,
      "! second choice
      second  TYPE string VALUE `B`,
      "! blocked for quality or for a customer
      blocked TYPE string VALUE `S`,
    END OF cs_category.

  CONSTANTS:
    "! Values of ty_s_plan-direction
    BEGIN OF cs_direction,
      "! from production into the storage
      in  TYPE string VALUE `I`,
      "! out of the storage onto a truck
      out TYPE string VALUE `O`,
    END OF cs_direction.

  TYPES:
    "! A hall or a zone: the outline the lanes are drawn in
    BEGIN OF ty_s_area,
      area   TYPE string,
      title  TYPE string,
      x      TYPE ty_number,
      y      TYPE ty_number,
      width  TYPE ty_number,
      height TYPE ty_number,
    END OF ty_s_area.
  TYPES ty_t_area TYPE STANDARD TABLE OF ty_s_area WITH EMPTY KEY.

  TYPES:
    "! A lane: one row of stacks, seen from above as a rectangle in metres.
    "! Its longer side is its depth, its shorter side its width.
    BEGIN OF ty_s_lane,
      lane       TYPE string,
      area       TYPE string,
      x          TYPE ty_number,
      y          TYPE ty_number,
      width      TYPE ty_number,
      height     TYPE ty_number,
      "! the side the lane fills up towards: up, down, left or right
      dir        TYPE string,
      "! not in use - no capacity, drawn hatched
      inactive   TYPE abap_bool,
      "! no putaway and no removal at the moment
      locked     TYPE abap_bool,
      "! date of the last stock count
      last_count TYPE d,
      "! what the people on the floor should know about it
      remark     TYPE string,
      "! the material the lane is meant for; empty when it is free for any
      target     TYPE string,
    END OF ty_s_lane.
  TYPES ty_t_lane TYPE STANDARD TABLE OF ty_s_lane WITH EMPTY KEY.

  TYPES:
    "! A material as it is stored: pallets of pieces.
    BEGIN OF ty_s_material,
      material  TYPE string,
      name      TYPE string,
      "! product group, for the stock by group
      prodgroup TYPE string,
      "! the side of a pallet that lies across the lane, in mm
      length_mm TYPE i,
      "! the side of a pallet that lies along the lane, in mm
      width_mm  TYPE i,
      "! the height a piece adds to its pallet, in mm
      thickness TYPE p LENGTH 5 DECIMALS 1,
      "! pieces on a pallet
      pieces    TYPE i,
      "! pallets on top of each other; 0 lets the monitor work it out
      stack     TYPE i,
      "! sales of the last twelve months, for the ABC class
      sales     TYPE ty_number,
      "! replenishment lead time in days, for the safety stock; 0 when it
      "! is not known
      lead_days TYPE i,
    END OF ty_s_material.
  TYPES ty_t_material TYPE STANDARD TABLE OF ty_s_material WITH EMPTY KEY.

  TYPES:
    "! One handling unit in a lane
    BEGIN OF ty_s_stock,
      lane     TYPE string,
      material TYPE string,
      hu       TYPE string,
      "! date of the goods receipt
      gr_date  TYPE d,
      "! cubic metres
      volume   TYPE ty_number,
      "! a value of cs_category
      category TYPE string,
      "! stock value in the currency of read_currency( )
      value    TYPE ty_amount,
      "! where it stands in the lane: 1 is at the back, the highest number
      "! at the front - the one that can be taken out
      seq      TYPE i,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  TYPES:
    "! A movement that is planned: a production order that will be put
    "! away, a delivery that will be loaded
    BEGIN OF ty_s_plan,
      "! a value of cs_direction
      direction TYPE string,
      material  TYPE string,
      plan_date TYPE d,
      "! cubic metres
      volume    TYPE ty_number,
    END OF ty_s_plan.
  TYPES ty_t_plan TYPE STANDARD TABLE OF ty_s_plan WITH EMPTY KEY.

  TYPES:
    "! A gate: where the trucks are loaded. Lanes near one are worth more
    BEGIN OF ty_s_gate,
      gate  TYPE string,
      title TYPE string,
      x     TYPE ty_number,
      y     TYPE ty_number,
    END OF ty_s_gate.
  TYPES ty_t_gate TYPE STANDARD TABLE OF ty_s_gate WITH EMPTY KEY.

  TYPES:
    "! How busy a lane was: putaways and removals of the last 30 days
    BEGIN OF ty_s_activity,
      lane      TYPE string,
      moves      TYPE i,
      last_move  TYPE d,
      "! warehouse tasks from or to the lane that are not confirmed yet
      open_tasks TYPE i,
    END OF ty_s_activity.
  TYPES ty_t_activity TYPE STANDARD TABLE OF ty_s_activity WITH EMPTY KEY.

  TYPES:
    "! What lay in a lane on a day in the past
    BEGIN OF ty_s_history,
      hist_date    TYPE d,
      lane         TYPE string,
      "! cubic metres
      quantity     TYPE ty_number,
      "! of it older than 90 days on that day
      old_quantity TYPE ty_number,
    END OF ty_s_history.
  TYPES ty_t_history TYPE STANDARD TABLE OF ty_s_history WITH EMPTY KEY.

  TYPES:
    "! What went out of the storage of a material in one month: deliveries
    "! and consumption, for the XYZ class and the safety stock
    BEGIN OF ty_s_demand,
      material TYPE string,
      "! the month as YYYYMM
      period   TYPE string,
      "! cubic metres
      quantity TYPE ty_number,
    END OF ty_s_demand.
  TYPES ty_t_demand TYPE STANDARD TABLE OF ty_s_demand WITH EMPTY KEY.

  METHODS read_areas
    RETURNING
      VALUE(result) TYPE ty_t_area.

  METHODS read_lanes
    RETURNING
      VALUE(result) TYPE ty_t_lane.

  METHODS read_materials
    RETURNING
      VALUE(result) TYPE ty_t_material.

  METHODS read_stock
    RETURNING
      VALUE(result) TYPE ty_t_stock.

  METHODS read_plan
    RETURNING
      VALUE(result) TYPE ty_t_plan.

  "! The currency the stock values are in, e.g. EUR
  METHODS read_currency
    RETURNING
      VALUE(result) TYPE string.

  METHODS read_gates
    RETURNING
      VALUE(result) TYPE ty_t_gate.

  METHODS read_activity
    RETURNING
      VALUE(result) TYPE ty_t_activity.

  "! The stock of every lane, day by day, for the last eight weeks
  METHODS read_history
    RETURNING
      VALUE(result) TYPE ty_t_history.

  "! What a cubic metre of capacity costs per month, in the currency of
  "! read_currency( ) - for the price of the space that is not used
  METHODS read_cost_rate
    RETURNING
      VALUE(result) TYPE ty_amount.

  "! What went out per material and month, for the twelve full months
  "! before the key date. A month without a row had nothing going out.
  METHODS read_demand
    RETURNING
      VALUE(result) TYPE ty_t_demand.

ENDINTERFACE.
