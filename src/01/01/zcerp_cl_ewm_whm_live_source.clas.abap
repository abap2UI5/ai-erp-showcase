"! <p class="shorttext synchronized" lang="en">Warehouse monitor - the stock of the system</p>
"!
"! The real data source of the monitor. It reads the system only through
"! business-api (github.com/abap-util/business-api) - no table or module of
"! the system is read here, only the monitor's own tables ZCERP_EWM_*:
"!
"! <ul>
"! <li>the lanes: the storage bins of the storage types of a lane
"! (cs_config-lane_types, zabaputil_if_bus_ewm_bin=>read_list) - the bin is
"! the lane, its coordinates the top left corner in the hall plan, its row of
"! lanes (AISLE) the area it is drawn in, its pallet places one behind the
"! other (MAXLE) its depth, a block for putaway or removal a locked lane.
"! What is maintained in table ZCERP_EWM_LANE - width,
"! depth, direction, inactive - is laid on top in
"! <em>zcerp_cl_ewm_whm_source_master</em>. A lane without coordinates is put
"! below the hall (z2ui5_cl_cci_floor_layout=>flow)</li>
"! <li>the gates: the bins of the dock doors (cs_config-gate_types)</li>
"! <li>the stock - one row per quant on a lane - from the EWM stock monitor
"! with the volume of its handling unit shared by its quants
"! (zabaputil_if_bus_ewm_stock=>read_physical_hu_volume), the value from
"! the valuation in the plant (zabaputil_if_bus_mm_mat=>read_valuation), the
"! pallet with its size and pieces from the unit PAL of the material master
"! (read_units) and the name (read_texts)</li>
"! <li>the planned goods issues of the next two weeks from the delivery
"! items (zabaputil_if_bus_sd_dlv=>read_open_items)</li>
"! <li>the demand of the last twelve months: the consumption of the plant
"! per month (zabaputil_if_bus_mm_gmvt=>read_consumption - deliveries,
"! orders and cost centres less their reversals), in m3 by the size of a
"! piece on its pallet</li>
"! <li>the moves of each lane from the confirmed warehouse tasks, the open
"! tasks of each lane (zabaputil_if_bus_ewm_wt=>count_by_bins)</li>
"! </ul>
"!
"! W100 uses a single in-memory snapshot of the simulated warehouse.
"!
"! What the system does not say stays empty: planned goods receipts from
"! production and the price of the space.
CLASS zcerp_cl_ewm_whm_live_source DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_whm_source.

    CONSTANTS:
      BEGIN OF cs_config,
        "! the plant and the warehouse the monitor reads
        plant        TYPE c LENGTH 4 VALUE '1000',
        warehouse    TYPE c LENGTH 4 VALUE 'W100',
        "! the storage types whose bins are lanes, and those of the gates
        lane_types   TYPE string VALUE `0040,0041,0042,0043`,
        gate_types   TYPE string VALUE `9040`,
        "! a lane without a maintained width is this wide (m)
        lane_width   TYPE zcerp_if_ewm_whm_source=>ty_number VALUE '2.6',
        "! a pallet place of a lane is this deep (m)
        place_depth  TYPE zcerp_if_ewm_whm_source=>ty_number VALUE '1.25',
        "! the stock value is converted to this currency
        currency     TYPE string VALUE `EUR`,
        "! a stock type starting like this is blocked stock
        cat_blocked  TYPE string VALUE `B`,
        "! the days of planned goods issues that are read
        plan_days    TYPE i VALUE 14,
        "! the days the moves of a lane are counted for
        move_days    TYPE i VALUE 30,
        "! the days back the last move of a lane is looked for
        last_days    TYPE i VALUE 90,
        "! stock older than this counts as old in the history
        old_days     TYPE i VALUE 90,
        "! the unit the volume is shown in
        unit_m3      TYPE c LENGTH 3 VALUE 'M3',
        "! the unit of a pallet in the material master (MARM)
        unit_pallet  TYPE c LENGTH 3 VALUE 'PAL',
      END OF cs_config.

    TYPES:
      "! A quant on a bin, as far as the monitor reads it
      BEGIN OF ty_s_row,
        bin          TYPE string,
        storage_type TYPE string,
        hu           TYPE string,
        material     TYPE string,
        name         TYPE string,
        gr_date      TYPE d,
        "! the share of the volume of its handling unit, m3
        volume       TYPE zcerp_if_ewm_whm_source=>ty_number,
        value        TYPE zcerp_if_ewm_whm_source=>ty_amount,
        cat          TYPE string,
        "! the pallet of the material: across and along the lane, the height
        "! of its goods (mm), its pieces
        length_mm    TYPE i,
        width_mm     TYPE i,
        height_mm    TYPE i,
        pieces       TYPE i,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    TYPES:
      "! A storage bin that is a lane, as far as the monitor reads it
      BEGIN OF ty_s_bin,
        lane   TYPE string,
        type   TYPE string,
        "! the row of lanes it stands in
        aisle  TYPE string,
        "! the top left corner (m); 0 / 0: no place in the hall plan
        x      TYPE zcerp_if_ewm_whm_source=>ty_number,
        y      TYPE zcerp_if_ewm_whm_source=>ty_number,
        width  TYPE zcerp_if_ewm_whm_source=>ty_number,
        depth  TYPE zcerp_if_ewm_whm_source=>ty_number,
        locked TYPE abap_bool,
      END OF ty_s_bin.
    TYPES ty_t_bin TYPE STANDARD TABLE OF ty_s_bin WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_range,
        sign   TYPE c LENGTH 1,
        option TYPE c LENGTH 2,
        low    TYPE c LENGTH 40,
        high   TYPE c LENGTH 40,
      END OF ty_s_range.
    TYPES ty_t_range TYPE STANDARD TABLE OF ty_s_range WITH EMPTY KEY.

    TYPES:
      "! the moves of one bin, from one side of the warehouse task
      BEGIN OF ty_s_move,
        bin     TYPE string,
        moves   TYPE i,
        last_at TYPE timestamp,
      END OF ty_s_move.
    TYPES ty_t_move TYPE STANDARD TABLE OF ty_s_move WITH EMPTY KEY.

    TYPES:
      "! What went out of a material in a month, as far as the demand needs it
      BEGIN OF ty_s_issue,
        material TYPE string,
        "! the month as YYYYMM
        period   TYPE string,
        "! the quantity in the unit of the material; less the reversals
        quantity TYPE decfloat34,
        "! the quantity in m3 when the unit is a volume; else the quantity
        "! counts pieces
        m3       TYPE decfloat34,
      END OF ty_s_issue.
    TYPES ty_t_issue TYPE STANDARD TABLE OF ty_s_issue WITH EMPTY KEY.

    "! @parameter key_date | the day the stock is read for - today when left out
    METHODS constructor
      IMPORTING
        key_date TYPE d OPTIONAL.

    "! Takes the bins and the stock as they were read - the half of the
    "! source that does not touch the system, and that the unit tests drive.
    METHODS rows_take
      IMPORTING
        rows  TYPE ty_t_row
        bins  TYPE ty_t_bin
        gates TYPE zcerp_if_ewm_whm_source=>ty_t_gate OPTIONAL.

    "! The lanes laid out: those with a place where the bin says, as wide and
    "! as deep as they are; the others below them, one block of rows per
    "! storage type (z2ui5_cl_cci_floor_layout=>flow).
    CLASS-METHODS layout
      IMPORTING
        bins          TYPE ty_t_bin
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_whm_source=>ty_t_lane.

    "! One outline around the lanes of each area, with room for its title
    "! (z2ui5_cl_cci_floor_layout=>areas).
    CLASS-METHODS areas_of
      IMPORTING
        lanes         TYPE zcerp_if_ewm_whm_source=>ty_t_lane
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_whm_source=>ty_t_area.

    "! The open warehouse tasks of the bins laid onto the activity of the
    "! lanes: the bins are lane keys already (moves_merge).
    CLASS-METHODS tasks_take
      IMPORTING
        activity      TYPE zcerp_if_ewm_whm_source=>ty_t_activity
        tasks         TYPE ty_t_move
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_whm_source=>ty_t_activity.

    "! The moves of the bins: into a bin and out of it, counted together, and
    "! the later of the two last moves.
    CLASS-METHODS moves_merge
      IMPORTING
        moves_in      TYPE ty_t_move
        moves_out     TYPE ty_t_move
      RETURNING
        VALUE(result) TYPE ty_t_move.

    "! The demand per material and month out of what went out: m3 where the
    "! unit was a volume, else pieces times the volume a piece takes on its
    "! pallet. A material without either is left out.
    CLASS-METHODS demand_of
      IMPORTING
        issues        TYPE ty_t_issue
        materials     TYPE zcerp_if_ewm_whm_source=>ty_t_material
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_whm_source=>ty_t_demand.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mv_key_date TYPE d.
    DATA mv_read     TYPE abap_bool.
    DATA mt_lane     TYPE zcerp_if_ewm_whm_source=>ty_t_lane.
    DATA mt_gate     TYPE zcerp_if_ewm_whm_source=>ty_t_gate.
    DATA mt_stock    TYPE zcerp_if_ewm_whm_source=>ty_t_stock.
    DATA mt_material TYPE zcerp_if_ewm_whm_source=>ty_t_material.
    "! the activity, read once per instance: the calculation and the
    "! proposals all ask for it in one roundtrip
    DATA mt_activity TYPE zcerp_if_ewm_whm_source=>ty_t_activity.
    DATA mv_activity TYPE abap_bool.
    DATA mv_snapped  TYPE abap_bool.
    TYPES:
      BEGIN OF ty_s_snapshot,
        snap_date    TYPE d,
        lane         TYPE c LENGTH 18,
        quantity     TYPE p LENGTH 8 DECIMALS 3,
        old_quantity TYPE p LENGTH 8 DECIMALS 3,
        moves        TYPE i,
        last_move    TYPE d,
      END OF ty_s_snapshot.
    "! today's snapshot of the sample, in memory
    DATA mt_snap     TYPE STANDARD TABLE OF ty_s_snapshot WITH EMPTY KEY.

    METHODS read.
    "! the bins of some storage types, with their place
    METHODS bins_read
      IMPORTING
        types         TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_bin.
    METHODS rows_read
      IMPORTING
        bins          TYPE ty_t_bin
      RETURNING
        VALUE(result) TYPE ty_t_row.
    METHODS moves_read
      IMPORTING
        days          TYPE i
      RETURNING
        VALUE(result) TYPE ty_t_move.
    "! Capture stock and moves once per monitor instance.
    METHODS snapshot.
    METHODS tasks_read
      RETURNING
        VALUE(result) TYPE ty_t_move.
    "! the counts of business-api as moves of the bins
    CLASS-METHODS moves_of_counts
      IMPORTING
        counts        TYPE zabaputil_if_bus_ewm_wt=>ty_t_bin_count
      RETURNING
        VALUE(result) TYPE ty_t_move.
    METHODS timestamp_of
      IMPORTING
        day           TYPE d
      RETURNING
        VALUE(result) TYPE timestamp.
    "! the storage types of a list as a range
    CLASS-METHODS types_range
      IMPORTING
        types         TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_range.

ENDCLASS.

CLASS zcerp_cl_ewm_whm_live_source IMPLEMENTATION.

  METHOD constructor.

    mv_key_date = COND #( WHEN key_date IS INITIAL THEN zabaputil_cl_util_util_context=>time_get_user_now( )-date ELSE key_date ).

  ENDMETHOD.

  METHOD read.

    " once per instance: every read of the interface starts from these
    IF mv_read = abap_true.
      RETURN.
    ENDIF.

    DATA(lt_bin) = bins_read( cs_config-lane_types ).
    DATA(lt_gate) = VALUE zcerp_if_ewm_whm_source=>ty_t_gate(
                      FOR g IN bins_read( cs_config-gate_types )
                      ( gate = g-lane title = g-lane x = g-x y = g-y ) ).
    rows_take( rows  = rows_read( lt_bin )
               bins  = lt_bin
               gates = lt_gate ).

  ENDMETHOD.

  METHOD types_range.

    SPLIT types AT `,` INTO TABLE DATA(lt_type).
    LOOP AT lt_type INTO DATA(lv_type).
      INSERT VALUE #( sign = 'I' option = 'EQ' low = condense( lv_type ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD bins_read.

    DATA lt_lagp     TYPE zabaputil_if_bus_ewm_bin=>ty_t_lagp.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_bapiret  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    zabaputil_cl_bus_factory=>ewm_bin( )->read_list( EXPORTING iv_lgnum    = cs_config-warehouse
                                                               it_lgtyp    = types_range( types )
                                                     IMPORTING et_data     = lt_lagp
                                                               ev_is_error = lv_is_error
                                                               et_bapiret  = lt_bapiret ).
    " no bins is an answer: no lanes
    IF lv_is_error = abap_true.
      RETURN.
    ENDIF.

    LOOP AT lt_lagp INTO DATA(ls_lagp).
      INSERT VALUE #( lane   = zabaputil_cl_util_util_context=>conv_alpha_out( condense( ls_lagp-lgpla ) )
                      type   = condense( ls_lagp-lgtyp )
                      aisle  = condense( ls_lagp-aisle )
                      x      = ls_lagp-x_cord
                      y      = ls_lagp-y_cord
                      width  = cs_config-lane_width
                      depth  = ls_lagp-maxle * cs_config-place_depth
                      locked = xsdbool( ls_lagp-skzue IS NOT INITIAL OR ls_lagp-skzua IS NOT INITIAL ) )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD rows_read.

    " the physical stock of the warehouse, one row per quant, with its share
    " of the volume of its handling unit
    DATA lt_monitor  TYPE zabaputil_if_bus_ewm_stock=>ty_t_stock_mon.
    DATA lt_makt     TYPE zabaputil_if_bus_mm_mat=>ty_t_makt.
    DATA lt_marm     TYPE zabaputil_if_bus_mm_mat=>ty_t_marm.
    DATA lt_value    TYPE zabaputil_if_bus_mm_mat=>ty_t_valuation.
    DATA lt_material TYPE ty_t_range.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_bapiret  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_price    TYPE decfloat34.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical_hu_volume( EXPORTING iv_lgnum    = cs_config-warehouse
                                                                     IMPORTING et_stock    = lt_monitor
                                                                               ev_is_error = lv_is_error
                                                                               et_bapiret  = lt_bapiret ).
    " no stock is an answer, not an error
    IF lv_is_error = abap_true.
      RETURN.
    ENDIF.

    " only what lies on a lane - the rest of the warehouse is not the
    " monitor's business
    DATA lt_known TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.
    LOOP AT bins INTO DATA(ls_bin).
      INSERT ls_bin-lane INTO TABLE lt_known.
    ENDLOOP.
    DELETE lt_monitor WHERE matnr IS INITIAL.
    LOOP AT lt_monitor INTO DATA(ls_quant).
      DATA(lv_tabix) = sy-tabix.
      IF NOT line_exists( lt_known[ table_line = zabaputil_cl_util_util_context=>conv_alpha_out( condense( ls_quant-lgpla ) ) ] ).
        DELETE lt_monitor INDEX lv_tabix.
        CONTINUE.
      ENDIF.
      IF NOT line_exists( lt_material[ low = ls_quant-matnr ] ).
        INSERT VALUE #( sign = 'I' option = 'EQ' low = ls_quant-matnr ) INTO TABLE lt_material.
      ENDIF.
    ENDLOOP.
    IF lt_monitor IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lo_mat) = zabaputil_cl_bus_factory=>mm_mat( ).
    lo_mat->read_texts( EXPORTING it_matnr    = lt_material
                        IMPORTING et_makt     = lt_makt
                                  ev_is_error = lv_is_error
                                  et_bapiret  = lt_bapiret ).
    lo_mat->read_units( EXPORTING it_matnr    = lt_material
                                  iv_meinh    = cs_config-unit_pallet
                        IMPORTING et_marm     = lt_marm
                                  ev_is_error = lv_is_error
                                  et_bapiret  = lt_bapiret ).
    lo_mat->read_valuation( EXPORTING it_matnr     = lt_material
                                      iv_bwkey     = cs_config-plant
                            IMPORTING et_valuation = lt_value
                                      ev_is_error  = lv_is_error
                                      et_bapiret   = lt_bapiret ).

    LOOP AT lt_monitor INTO ls_quant.

      DATA(lv_material) = condense( ls_quant-matnr ).
      DATA(ls_row) = VALUE ty_s_row( bin          = zabaputil_cl_util_util_context=>conv_alpha_out( condense( ls_quant-lgpla ) )
                                     storage_type = condense( ls_quant-lgtyp )
                                     hu           = condense( ls_quant-huident )
                                     material     = lv_material
                                     gr_date      = ls_quant-ui_wdatu
                                     cat          = ls_quant-cat ).

      LOOP AT lt_makt INTO DATA(ls_makt) WHERE matnr = ls_quant-matnr.
        ls_row-name = ls_makt-maktx.
      ENDLOOP.

      " the pallet: its size in mm, its pieces
      LOOP AT lt_marm INTO DATA(ls_marm) WHERE matnr = ls_quant-matnr AND umren > 0.
        ls_row-pieces = ls_marm-umrez / ls_marm-umren.
        IF ls_marm-meabm = 'MM' OR ls_marm-meabm IS INITIAL.
          ls_row-length_mm = ls_marm-laeng.
          ls_row-width_mm  = ls_marm-breit.
          ls_row-height_mm = ls_marm-hoehe.
        ELSEIF ls_marm-meabm = 'CM'.
          ls_row-length_mm = ls_marm-laeng * 10.
          ls_row-width_mm  = ls_marm-breit * 10.
          ls_row-height_mm = ls_marm-hoehe * 10.
        ELSEIF ls_marm-meabm = 'M'.
          ls_row-length_mm = ls_marm-laeng * 1000.
          ls_row-width_mm  = ls_marm-breit * 1000.
          ls_row-height_mm = ls_marm-hoehe * 1000.
        ENDIF.
      ENDLOOP.

      " the volume: the share of the net volume of the handling unit, in m3
      IF ls_quant-volum > 0.
        IF ls_quant-unit_v = cs_config-unit_m3.
          ls_row-volume = ls_quant-volum.
        ELSE.
          TRY.
              ls_row-volume = zabaputil_cl_util_util_context=>unit_convert( val       = CONV decfloat34( ls_quant-volum )
                                                                           unit_from = ls_quant-unit_v
                                                                           unit_to   = cs_config-unit_m3 ).
            CATCH zabaputil_cx_util_util_error.
              " a unit without a conversion to m3 - no volume
              CLEAR ls_row-volume.
          ENDTRY.
        ENDIF.
      ENDIF.

      " the value: the price of the valuation - the moving average price for
      " price control V, else the standard price -, per price unit, in the
      " currency of the monitor
      LOOP AT lt_value INTO DATA(ls_value) WHERE matnr = ls_quant-matnr AND peinh > 0.
        lv_price = COND #( WHEN ls_value-vprsv = 'V' THEN ls_value-verpr ELSE ls_value-stprs ).
        ls_row-value = ls_quant-quan * lv_price / ls_value-peinh.
        IF ls_value-waers <> cs_config-currency AND ls_value-waers IS NOT INITIAL.
          TRY.
              ls_row-value = zabaputil_cl_util_util_context=>currency_convert( val           = CONV decfloat34( ls_row-value )
                                                                              currency_from = ls_value-waers
                                                                              currency_to   = cs_config-currency
                                                                              date          = mv_key_date ).
            CATCH zabaputil_cx_util_util_error.
              " no exchange rate - no value
              CLEAR ls_row-value.
          ENDTRY.
        ENDIF.
      ENDLOOP.

      INSERT ls_row INTO TABLE result.

    ENDLOOP.

    SORT result BY bin hu.

  ENDMETHOD.

  METHOD rows_take.

    mv_read = abap_true.
    CLEAR mt_stock.
    CLEAR mt_material.

    mt_lane = layout( bins ).
    mt_gate = gates.

    DATA lt_known TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.
    LOOP AT mt_lane INTO DATA(ls_lane).
      INSERT ls_lane-lane INTO TABLE lt_known.
    ENDLOOP.

    LOOP AT rows INTO DATA(ls_row).

      DATA(lv_lane)     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_row-bin ).
      DATA(lv_material) = condense( ls_row-material ).
      IF lv_material IS INITIAL OR NOT line_exists( lt_known[ table_line = lv_lane ] ).
        CONTINUE.
      ENDIF.

      INSERT VALUE #( lane     = lv_lane
                      material = lv_material
                      hu       = condense( ls_row-hu )
                      gr_date  = ls_row-gr_date
                      volume   = ls_row-volume
                      value    = ls_row-value
                      category = COND #( WHEN ls_row-cat CP |{ cs_config-cat_blocked }*|
                                         THEN zcerp_if_ewm_whm_source=>cs_category-blocked ) )
             INTO TABLE mt_stock.

      IF line_exists( mt_material[ material = lv_material ] ).
        CONTINUE.
      ENDIF.

      " the product group: the part of the number before its hyphen
      DATA(lv_name) = condense( ls_row-name ).
      INSERT VALUE #( material  = lv_material
                      name      = COND #( WHEN lv_name IS INITIAL THEN lv_material ELSE lv_name )
                      prodgroup = COND #( WHEN lv_material CA `-` THEN substring_before( val = lv_material
                                                                                           sub = `-` ) )
                      length_mm = ls_row-length_mm
                      width_mm  = ls_row-width_mm
                      thickness = COND #( WHEN ls_row-pieces > 0 THEN CONV decfloat34( ls_row-height_mm ) / ls_row-pieces )
                      pieces    = ls_row-pieces )
             INTO TABLE mt_material.

    ENDLOOP.

    " The stock does not say where in the lane a pallet stands. A lane is
    " filled from the back, so the oldest is taken to stand there.
    SORT mt_stock BY lane ASCENDING gr_date ASCENDING hu ASCENDING.
    DATA(lv_last) = ``.
    DATA(lv_seq) = 0.
    LOOP AT mt_stock ASSIGNING FIELD-SYMBOL(<stock>).
      IF <stock>-lane <> lv_last.
        lv_last = <stock>-lane.
        lv_seq  = 0.
      ENDIF.
      lv_seq      = lv_seq + 1.
      <stock>-seq = lv_seq.
    ENDLOOP.

    SORT mt_material BY material ASCENDING.

  ENDMETHOD.

  METHOD layout.

    DATA lt_box    TYPE z2ui5_cl_cci_floor_layout=>ty_t_box.
    DATA lt_locked TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.

    " the lanes with a place first, by row; then the others, one block of
    " rows per storage type
    DATA(lt_bin) = bins.
    LOOP AT lt_bin ASSIGNING FIELD-SYMBOL(<bin>).
      <bin>-lane = zabaputil_cl_util_util_context=>conv_alpha_out( <bin>-lane ).
      IF <bin>-locked = abap_true.
        INSERT <bin>-lane INTO TABLE lt_locked.
      ENDIF.
    ENDLOOP.
    SORT lt_bin BY type ASCENDING aisle ASCENDING lane ASCENDING.

    LOOP AT lt_bin INTO DATA(ls_bin) WHERE x <> 0 OR y <> 0.
      INSERT VALUE #( key    = ls_bin-lane
                      group  = COND #( WHEN ls_bin-aisle IS NOT INITIAL THEN |Lane { ls_bin-aisle }| ELSE `Hall` )
                      x      = ls_bin-x
                      y      = ls_bin-y
                      width  = COND #( WHEN ls_bin-width > 0 THEN ls_bin-width ELSE cs_config-lane_width )
                      height = COND #( WHEN ls_bin-depth > 0 THEN ls_bin-depth ELSE 10 )
                      placed = abap_true ) INTO TABLE lt_box.
    ENDLOOP.
    LOOP AT lt_bin INTO ls_bin WHERE x = 0 AND y = 0 AND type IS NOT INITIAL.
      " a lane without a size is drawn as a common one
      INSERT VALUE #( key    = ls_bin-lane
                      group  = |Storage type { ls_bin-type }|
                      width  = COND #( WHEN ls_bin-width > 0 THEN ls_bin-width ELSE cs_config-lane_width )
                      height = COND #( WHEN ls_bin-depth > 0 THEN ls_bin-depth ELSE 10 ) ) INTO TABLE lt_box.
    ENDLOOP.
    LOOP AT lt_bin INTO ls_bin WHERE x = 0 AND y = 0 AND type IS INITIAL.
      INSERT VALUE #( key    = ls_bin-lane
                      group  = `Without storage type`
                      width  = COND #( WHEN ls_bin-width > 0 THEN ls_bin-width ELSE cs_config-lane_width )
                      height = COND #( WHEN ls_bin-depth > 0 THEN ls_bin-depth ELSE 10 ) ) INTO TABLE lt_box.
    ENDLOOP.

    lt_box = z2ui5_cl_cci_floor_layout=>flow( boxes     = lt_box
                                              per_row   = 20
                                              gap       = '0.4'
                                              row_gap   = 2
                                              group_gap = 6 ).

    LOOP AT lt_box INTO DATA(ls_box).
      ls_bin = lt_bin[ lane = ls_box-key ].
      INSERT VALUE #( lane   = ls_box-key
                      area   = ls_box-group
                      x      = ls_box-x
                      y      = ls_box-y
                      width  = ls_box-width
                      height = ls_box-height
                      dir    = `up`
                      locked = xsdbool( line_exists( lt_locked[ table_line = ls_box-key ] ) ) )
             INTO TABLE result ASSIGNING FIELD-SYMBOL(<lane>).
      " the size the calculation goes by: none where none is known
      IF ls_bin-width <= 0 OR ls_bin-depth <= 0.
        CLEAR: <lane>-width, <lane>-height.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD areas_of.

    DATA lt_box TYPE z2ui5_cl_cci_floor_layout=>ty_t_box.

    " a lane without a size is drawn as a common one
    LOOP AT lanes INTO DATA(ls_lane).
      DATA(lv_across) = xsdbool( ls_lane-dir = `left` OR ls_lane-dir = `right` ).
      INSERT VALUE #( key    = ls_lane-lane
                      group  = ls_lane-area
                      x      = ls_lane-x
                      y      = ls_lane-y
                      width  = COND #( WHEN ls_lane-width > 0 THEN ls_lane-width
                                       WHEN lv_across = abap_true THEN 10 ELSE cs_config-lane_width )
                      height = COND #( WHEN ls_lane-height > 0 THEN ls_lane-height
                                       WHEN lv_across = abap_true THEN cs_config-lane_width ELSE 10 )
                      placed = abap_true ) INTO TABLE lt_box.
    ENDLOOP.

    LOOP AT z2ui5_cl_cci_floor_layout=>areas( boxes       = lt_box
                                              margin      = 1
                                              title_space = 2 ) INTO DATA(ls_area).
      INSERT VALUE #( area   = ls_area-key
                      title  = ls_area-title
                      x      = ls_area-x
                      y      = ls_area-y
                      width  = ls_area-width
                      height = ls_area-height ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_lanes.

    read( ).
    result = mt_lane.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_areas.

    read( ).
    result = areas_of( mt_lane ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_stock.

    read( ).
    result = mt_stock.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_materials.

    read( ).
    result = mt_material.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_plan.

    " the goods issues of the next days that have not happened yet, in the
    " volume of the delivery item - converted to m3 here, the item keeps it
    " in the unit it was entered in
    DATA lt_items    TYPE zabaputil_if_bus_sd_dlv=>ty_t_open_item.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_bapiret  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_m3 TYPE f.
    CONSTANTS lc_m3 TYPE c LENGTH 3 VALUE 'M3'.

    DATA(lv_until) = CONV d( mv_key_date + cs_config-plan_days ).

    zabaputil_cl_bus_factory=>sd_dlv( )->read_open_items( EXPORTING iv_werks     = cs_config-plant
                                                                    iv_lgnum     = cs_config-warehouse
                                                                    iv_date_from = mv_key_date
                                                                    iv_date_to   = lv_until
                                                          IMPORTING et_items     = lt_items
                                                                    ev_is_error  = lv_is_error
                                                                    et_bapiret   = lt_bapiret ).

    LOOP AT lt_items INTO DATA(ls_item) WHERE volum > 0.
      TRY.
          lv_m3 = zabaputil_cl_util_util_context=>unit_convert( val       = CONV decfloat34( ls_item-volum )
                                                           unit_from = ls_item-voleh
                                                           unit_to   = lc_m3 ).
        CATCH zabaputil_cx_util_util_error.
          " a unit without a conversion to m3 - the item has no volume
          " here
          CONTINUE.
      ENDTRY.
      INSERT VALUE #( direction = zcerp_if_ewm_whm_source=>cs_direction-out
                      material  = condense( ls_item-matnr )
                      plan_date = ls_item-wadat
                      volume    = lv_m3 ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_activity.

    IF mv_activity = abap_true.
      result = mt_activity.
      RETURN.
    ENDIF.

    snapshot( ).

    LOOP AT mt_snap INTO DATA(ls_snap).
      INSERT VALUE #( lane      = ls_snap-lane
                      moves     = ls_snap-moves
                      last_move = ls_snap-last_move ) INTO TABLE result.
    ENDLOOP.

    " the open tasks are now, not of the day's snapshot
    result = tasks_take( activity = result
                         tasks    = tasks_read( ) ).
    mt_activity = result.
    mv_activity = abap_true.

  ENDMETHOD.

  METHOD tasks_read.

    " the warehouse tasks not confirmed yet: from a bin and to it
    DATA lt_from     TYPE zabaputil_if_bus_ewm_wt=>ty_t_bin_count.
    DATA lt_to       TYPE zabaputil_if_bus_ewm_wt=>ty_t_bin_count.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_bapiret  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    zabaputil_cl_bus_factory=>ewm_wt( )->count_by_bins( EXPORTING iv_lgnum    = cs_config-warehouse
                                                        IMPORTING et_from     = lt_from
                                                                  et_to       = lt_to
                                                                  ev_is_error = lv_is_error
                                                                  et_bapiret  = lt_bapiret ).

    result = moves_merge( moves_in  = moves_of_counts( lt_to )
                          moves_out = moves_of_counts( lt_from ) ).

  ENDMETHOD.

  METHOD moves_of_counts.

    LOOP AT counts INTO DATA(ls_count).
      INSERT VALUE #( bin     = ls_count-lgpla
                      moves   = ls_count-tasks
                      last_at = ls_count-last_at ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD tasks_take.

    " the open tasks of a bin go to its lane; a lane without a snapshot
    " row gets one
    result = activity.
    LOOP AT tasks INTO DATA(ls_task) WHERE moves > 0.
      ASSIGN result[ lane = ls_task-bin ] TO FIELD-SYMBOL(<activity>).
      IF sy-subrc <> 0.
        INSERT VALUE #( lane = ls_task-bin ) INTO TABLE result ASSIGNING <activity>.
      ENDIF.
      <activity>-open_tasks = <activity>-open_tasks + ls_task-moves.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_history.

    snapshot( ).

    DATA(lv_from) = CONV d( mv_key_date - 56 ).

    LOOP AT mt_snap INTO DATA(ls_snap) WHERE snap_date >= lv_from AND snap_date <= mv_key_date.
      INSERT VALUE #( hist_date    = ls_snap-snap_date
                      lane         = ls_snap-lane
                      quantity     = ls_snap-quantity
                      old_quantity = ls_snap-old_quantity ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD snapshot.

    " Capture the current state once per monitor instance.
    IF mv_snapped = abap_true.
      RETURN.
    ENDIF.
    mv_snapped = abap_true.

    read( ).

    DATA(lt_moves) = moves_read( cs_config-move_days ).
    DATA(lt_last)  = moves_read( cs_config-last_days ).

    DATA lt_snap TYPE STANDARD TABLE OF ty_s_snapshot WITH EMPTY KEY.

    LOOP AT mt_lane INTO DATA(ls_lane).

      DATA(ls_snap) = VALUE ty_s_snapshot( snap_date = mv_key_date
                                           lane      = ls_lane-lane ).

      LOOP AT mt_stock INTO DATA(ls_stock) WHERE lane = ls_lane-lane.
        ls_snap-quantity = ls_snap-quantity + ls_stock-volume.
        IF ls_stock-gr_date IS NOT INITIAL AND mv_key_date - ls_stock-gr_date > cs_config-old_days.
          ls_snap-old_quantity = ls_snap-old_quantity + ls_stock-volume.
        ENDIF.
      ENDLOOP.

      ls_snap-moves = VALUE #( lt_moves[ bin = ls_lane-lane ]-moves OPTIONAL ).

      " the last move within the window; without one it was at least as
      " long ago as the window reaches
      DATA(lv_last_at) = VALUE #( lt_last[ bin = ls_lane-lane ]-last_at OPTIONAL ).
      IF lv_last_at IS INITIAL.
        ls_snap-last_move = mv_key_date - cs_config-last_days.
      ELSE.
        TRY.
            zabaputil_cl_util_util_context=>time_stampl_to_tz( EXPORTING val  = CONV timestampl( lv_last_at )
                                              tz   = zabaputil_cl_util_util_context=>time_get_user_timezone( )
                                    IMPORTING date = ls_snap-last_move ).
          CATCH zabaputil_cx_util_util_error.
            " a time stamp the system cannot read: the window's start it is
            ls_snap-last_move = mv_key_date - cs_config-last_days.
        ENDTRY.
      ENDIF.

      INSERT ls_snap INTO TABLE lt_snap.

    ENDLOOP.

    mt_snap = lt_snap.

  ENDMETHOD.

  METHOD moves_read.

    " the confirmed warehouse tasks of the warehouse since that day: into a
    " bin and out of it
    DATA lt_from     TYPE zabaputil_if_bus_ewm_wt=>ty_t_bin_count.
    DATA lt_to       TYPE zabaputil_if_bus_ewm_wt=>ty_t_bin_count.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_bapiret  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA lv_day TYPE d.
    lv_day = mv_key_date - days.

    zabaputil_cl_bus_factory=>ewm_wt( )->count_by_bins( EXPORTING iv_lgnum     = cs_config-warehouse
                                                                  iv_confirmed = abap_true
                                                                  iv_since     = timestamp_of( lv_day )
                                                        IMPORTING et_from      = lt_from
                                                                  et_to        = lt_to
                                                                  ev_is_error  = lv_is_error
                                                                  et_bapiret   = lt_bapiret ).

    result = moves_merge( moves_in  = moves_of_counts( lt_to )
                          moves_out = moves_of_counts( lt_from ) ).

  ENDMETHOD.

  METHOD moves_merge.

    LOOP AT moves_in INTO DATA(ls_move).
      INSERT ls_move INTO TABLE result.
    ENDLOOP.
    LOOP AT moves_out INTO ls_move.
      INSERT ls_move INTO TABLE result.
    ENDLOOP.

    " one line per lane: the moves added up, the latest move kept
    DATA lt_merged TYPE ty_t_move.
    LOOP AT result INTO ls_move.
      DATA(lv_bin) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_move-bin ).
      IF lv_bin IS INITIAL.
        CONTINUE.
      ENDIF.
      ASSIGN lt_merged[ bin = lv_bin ] TO FIELD-SYMBOL(<merged>).
      IF sy-subrc <> 0.
        INSERT VALUE #( bin = lv_bin ) INTO TABLE lt_merged ASSIGNING <merged>.
      ENDIF.
      <merged>-moves = <merged>-moves + ls_move-moves.
      IF ls_move-last_at > <merged>-last_at.
        <merged>-last_at = ls_move-last_at.
      ENDIF.
    ENDLOOP.

    SORT lt_merged BY bin ASCENDING.
    result = lt_merged.

  ENDMETHOD.

  METHOD timestamp_of.

    TRY.
        result = zabaputil_cl_util_util_context=>time_stampl_from_tz( date = day
                                           time = '000000'
                                           tz   = zabaputil_cl_util_util_context=>time_get_user_timezone( ) ).
      CATCH zabaputil_cx_util_util_error.
        " no usable time zone: midnight UTC is close enough for a window
        result = zabaputil_cl_util_util_context=>time_stampl_from_tz( date = day
                                           time = '000000' ).
    ENDTRY.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_demand.

    " what went out of the monitor's materials in the plant, month by month,
    " in the twelve months before the month of the key date
    DATA lt_consumption TYPE zabaputil_if_bus_mm_gmvt=>ty_t_consumption.
    DATA lt_matnr       TYPE ty_t_range.
    DATA lt_issue       TYPE ty_t_issue.
    DATA lv_is_error    TYPE abap_bool.
    DATA lt_bapiret     TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    read( ).
    IF mt_material IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT mt_material INTO DATA(ls_material).
      INSERT VALUE #( sign = 'I' option = 'EQ' low = ls_material-material ) INTO TABLE lt_matnr.
    ENDLOOP.

    DATA(lt_period) = zcerp_cl_ewm_whm_calc=>periods_of( mv_key_date ).
    DATA(lv_from) = CONV d( |{ lt_period[ 1 ] }01| ).
    DATA(lv_to)   = CONV d( |{ mv_key_date(6) }01| ).
    lv_to = lv_to - 1.

    zabaputil_cl_bus_factory=>mm_gmvt( )->read_consumption(
      EXPORTING it_matnr       = lt_matnr
                it_werks       = VALUE ty_t_range( ( sign = 'I' option = 'EQ' low = cs_config-plant ) )
                iv_from        = lv_from
                iv_to          = lv_to
      IMPORTING et_consumption = lt_consumption
                ev_is_error    = lv_is_error
                et_bapiret     = lt_bapiret ).

    LOOP AT lt_consumption INTO DATA(ls_consumption).
      INSERT VALUE #( material = condense( ls_consumption-matnr )
                      period   = |{ ls_consumption-spmon }|
                      quantity = ls_consumption-menge
                      " a volume counts as it is; anything else counts pieces
                      m3       = COND #( WHEN ls_consumption-meins = cs_config-unit_m3 THEN ls_consumption-menge ) )
             INTO TABLE lt_issue.
    ENDLOOP.

    result = demand_of( issues    = lt_issue
                        materials = mt_material ).

  ENDMETHOD.

  METHOD demand_of.

    DATA lv_m3 TYPE decfloat34.

    LOOP AT issues INTO DATA(ls_issue).

      IF ls_issue-m3 <> 0.
        lv_m3 = ls_issue-m3.
      ELSE.
        DATA(ls_material) = VALUE #( materials[ material = ls_issue-material ] OPTIONAL ).
        IF ls_material-length_mm <= 0 OR ls_material-width_mm <= 0 OR ls_material-thickness <= 0.
          CONTINUE.
        ENDIF.
        lv_m3 = ls_issue-quantity * ls_material-length_mm * ls_material-width_mm * ls_material-thickness / 1000000000.
      ENDIF.

      ASSIGN result[ material = ls_issue-material period = ls_issue-period ] TO FIELD-SYMBOL(<demand>).
      IF sy-subrc <> 0.
        INSERT VALUE #( material = ls_issue-material
                        period   = ls_issue-period ) INTO TABLE result ASSIGNING <demand>.
      ENDIF.
      <demand>-quantity = <demand>-quantity + lv_m3.

    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_currency.

    result = cs_config-currency.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_gates.

    " the dock doors: bins of their own storage type
    read( ).
    result = mt_gate.

  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_cost_rate.

    " not in the system: what a cubic metre of space costs a month
    CLEAR result.

  ENDMETHOD.

ENDCLASS.
