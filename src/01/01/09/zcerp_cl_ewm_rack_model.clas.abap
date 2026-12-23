"! <p class="shorttext synchronized" lang="en">3D high-bay rack - fill levels and layout</p>
"!
"! What the 3D high-bay rack calculates, without a screen and without a
"! system - so it is tested as it is:
"! <ul>
"! <li>how full a tray is: the larger share of weight and volume against
"! the capacity of its bin; a bin without a capacity by its handling
"! units against how many fit</li>
"! <li>its colour: green up to half full, yellow up to 90 %, red from 90 %,
"! grey when the bin is blocked</li>
"! <li>the rack in 3D (z2ui5_cl_cci_hall_3d): every rack row a row of
"! stacks (compartments), every level a tray above the one below</li>
"! <li>a tray from above (z2ui5_cl_cci_floor_plan): its positions side by
"! side, one per handling unit and one for what lies loose, empty
"! positions as many as the bin takes</li>
"! </ul>
"! The screen and the code are English.
CLASS zcerp_cl_ewm_rack_model DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! A share from 0 to 1 - above 1: more than the capacity
    TYPES ty_share TYPE p LENGTH 9 DECIMALS 3.

    CONSTANTS:
      "! How full a tray is, in four colours
      BEGIN OF cs_band,
        low     TYPE string VALUE `LOW`,
        medium  TYPE string VALUE `MEDIUM`,
        full    TYPE string VALUE `FULL`,
        blocked TYPE string VALUE `BLOCKED`,
      END OF cs_band.

    "! From this share a tray is yellow
    CONSTANTS c_medium TYPE ty_share VALUE '0.5'.
    "! From this share a tray is red
    CONSTANTS c_full TYPE ty_share VALUE '0.9'.
    "! The least that is drawn full on a tray in 3D: an empty tray shows a
    "! green floor, so green is "empty or little" at a glance
    CONSTANTS c_fill_min TYPE ty_share VALUE '0.04'.

    CONSTANTS:
      "! The colours of the bands: green, yellow, red, grey - the same in the
      "! rack, on a tray and in the legend, whatever the theme
      BEGIN OF cs_color,
        low     TYPE string VALUE `#3fa45b`,
        medium  TYPE string VALUE `#e6b800`,
        full    TYPE string VALUE `#d9383a`,
        blocked TYPE string VALUE `#8a8f94`,
      END OF cs_color.

    " the rack in metres: a stack is this wide, a tray a little less; a
    " level is this high, the goods on a tray a little less; the gangway
    " between two rows of the rack
    CONSTANTS c_bay_width TYPE z2ui5_cl_cci_hall_3d=>ty_number VALUE '2.8'.
    CONSTANTS c_tray_width TYPE z2ui5_cl_cci_hall_3d=>ty_number VALUE '2.6'.
    CONSTANTS c_tray_depth TYPE z2ui5_cl_cci_hall_3d=>ty_number VALUE '1.1'.
    CONSTANTS c_level_pitch TYPE z2ui5_cl_cci_hall_3d=>ty_number VALUE '1.6'.
    CONSTANTS c_tray_height TYPE z2ui5_cl_cci_hall_3d=>ty_number VALUE '1.3'.
    CONSTANTS c_gangway TYPE z2ui5_cl_cci_hall_3d=>ty_number VALUE '2.9'.

    " a tray from above, in millimetres
    CONSTANTS c_plan_width TYPE i VALUE 2600.
    CONSTANTS c_plan_depth TYPE i VALUE 1100.
    CONSTANTS c_plan_gap TYPE i VALUE 40.

    TYPES:
      "! One colour of the legend and how many trays have it
      BEGIN OF ty_s_legend,
        band  TYPE string,
        text  TYPE string,
        state TYPE string,
        color TYPE string,
        count TYPE i,
      END OF ty_s_legend.
    TYPES ty_t_legend TYPE STANDARD TABLE OF ty_s_legend WITH EMPTY KEY.

    TYPES:
      "! What stands on one position of a tray: a handling unit, or the
      "! stock that lies loose
      BEGIN OF ty_s_carrier,
        key           TYPE string,
        "! 1, 2, ... from the left
        position      TYPE i,
        handling_unit TYPE string,
        weight        TYPE zcerp_if_ewm_rack_source=>ty_amount,
        volume        TYPE zcerp_if_ewm_rack_source=>ty_amount,
        "! its share of the capacity of one position
        share         TYPE ty_share,
        products      TYPE string_table,
        quantity      TYPE string,
      END OF ty_s_carrier.
    TYPES ty_t_carrier TYPE STANDARD TABLE OF ty_s_carrier WITH EMPTY KEY.

    TYPES:
      "! A row of the table of a tray - everything as the user reads it
      BEGIN OF ty_s_row,
        position      TYPE string,
        handling_unit TYPE string,
        product       TYPE string,
        description   TYPE string,
        batch         TYPE string,
        stock_type    TYPE string,
        quantity      TYPE string,
        weight        TYPE string,
        volume        TYPE string,
        share         TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    "! How full a tray is: the larger share of weight and volume against the
    "! capacity of its bin - by its handling units when the bin has no
    "! capacity in weight or volume, 0 when it has none at all
    CLASS-METHODS share_of
      IMPORTING
        tray          TYPE zcerp_if_ewm_rack_source=>ty_s_tray
      RETURNING
        VALUE(result) TYPE ty_share.

    "! The colour of a tray: blocked, else by its share
    CLASS-METHODS band_of
      IMPORTING
        tray          TYPE zcerp_if_ewm_rack_source=>ty_s_tray
      RETURNING
        VALUE(result) TYPE string.

    "! The colour of a share - not blocked
    CLASS-METHODS band_of_share
      IMPORTING
        share         TYPE ty_share
      RETURNING
        VALUE(result) TYPE string.

    "! The semantic state of a band: Success, Warning, Error - none for
    "! blocked; what a theme falls back on where no colour is given
    CLASS-METHODS state_of_band
      IMPORTING
        band          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The colour of a band (cs_color)
    CLASS-METHODS color_of_band
      IMPORTING
        band          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! A share in per cent, rounded: 0,96 becomes `96 %`
    CLASS-METHODS percent_text
      IMPORTING
        share         TYPE ty_share
      RETURNING
        VALUE(result) TYPE string.

    "! The block of a bin in words - initial: none
    CLASS-METHODS block_text
      IMPORTING
        tray          TYPE zcerp_if_ewm_rack_source=>ty_s_tray
      RETURNING
        VALUE(result) TYPE string.

    "! The rack in 3D: one box per tray, at its row, stack and level
    "! @parameter aisle | only this rack row - initial: all
    CLASS-METHODS boxes
      IMPORTING
        trays         TYPE zcerp_if_ewm_rack_source=>ty_t_tray
        aisle         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_hall_3d=>ty_t_box.

    "! The colours of the legend, each with how many trays have it
    "! @parameter aisle | only this rack row - initial: all
    CLASS-METHODS legend
      IMPORTING
        trays         TYPE zcerp_if_ewm_rack_source=>ty_t_tray
        aisle         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_legend.

    "! The rack rows of the rack, in order
    CLASS-METHODS aisles
      IMPORTING
        trays         TYPE zcerp_if_ewm_rack_source=>ty_t_tray
      RETURNING
        VALUE(result) TYPE string_table.

    "! What stands on the positions of a tray, from the left: its handling
    "! units, then what lies loose
    CLASS-METHODS carriers
      IMPORTING
        tray          TYPE zcerp_if_ewm_rack_source=>ty_s_tray
        contents      TYPE zcerp_if_ewm_rack_source=>ty_t_content
      RETURNING
        VALUE(result) TYPE ty_t_carrier.

    "! A tray from above: one item per position - the empty ones as many as
    "! the bin takes beyond what stands on it
    CLASS-METHODS plan_items
      IMPORTING
        tray          TYPE zcerp_if_ewm_rack_source=>ty_s_tray
        carriers      TYPE ty_t_carrier
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.

    "! The outline of a tray from above
    CLASS-METHODS plan_areas
      IMPORTING
        tray          TYPE zcerp_if_ewm_rack_source=>ty_s_tray
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.

    "! The rows of the table of a tray, by position
    CLASS-METHODS rows
      IMPORTING
        tray          TYPE zcerp_if_ewm_rack_source=>ty_s_tray
        contents      TYPE zcerp_if_ewm_rack_source=>ty_t_content
        carriers      TYPE ty_t_carrier
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! An amount with its unit, with a decimal comma: `0,96 M3` - initial when there is none
    CLASS-METHODS amount_text
      IMPORTING
        amount        TYPE zcerp_if_ewm_rack_source=>ty_amount
        unit          TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! How many positions a tray has: what the bin takes, at least what
    "! stands on it, at least one
    CLASS-METHODS positions_of
      IMPORTING
        tray          TYPE zcerp_if_ewm_rack_source=>ty_s_tray
        carriers      TYPE ty_t_carrier
      RETURNING
        VALUE(result) TYPE i.

    "! The share of a weight and a volume against a capacity
    CLASS-METHODS share_against
      IMPORTING
        weight        TYPE zcerp_if_ewm_rack_source=>ty_amount
        max_weight    TYPE zcerp_if_ewm_rack_source=>ty_amount
        volume        TYPE zcerp_if_ewm_rack_source=>ty_amount
        max_volume    TYPE zcerp_if_ewm_rack_source=>ty_amount
      RETURNING
        VALUE(result) TYPE ty_share.

ENDCLASS.


CLASS zcerp_cl_ewm_rack_model IMPLEMENTATION.

  METHOD share_of.

    IF tray-max_weight > 0 OR tray-max_volume > 0.
      result = share_against( weight     = tray-weight
                              max_weight = tray-max_weight
                              volume     = tray-volume
                              max_volume = tray-max_volume ).
    ELSEIF tray-max_units > 0.
      result = tray-units / tray-max_units.
    ENDIF.

  ENDMETHOD.

  METHOD share_against.

    DATA lv_share TYPE ty_share.

    IF max_weight > 0.
      result = weight / max_weight.
    ENDIF.
    IF max_volume > 0.
      lv_share = volume / max_volume.
      result = nmax( val1 = result
                     val2 = lv_share ).
    ENDIF.

  ENDMETHOD.

  METHOD band_of.

    IF tray-putaway_block = abap_true OR tray-removal_block = abap_true.
      result = cs_band-blocked.
    ELSE.
      result = band_of_share( share_of( tray ) ).
    ENDIF.

  ENDMETHOD.

  METHOD band_of_share.

    IF share >= c_full.
      result = cs_band-full.
    ELSEIF share >= c_medium.
      result = cs_band-medium.
    ELSE.
      result = cs_band-low.
    ENDIF.

  ENDMETHOD.

  METHOD state_of_band.

    result = SWITCH #( band
                       WHEN cs_band-low    THEN z2ui5_cl_cci_hall_3d=>cs_state-success
                       WHEN cs_band-medium THEN z2ui5_cl_cci_hall_3d=>cs_state-warning
                       WHEN cs_band-full   THEN z2ui5_cl_cci_hall_3d=>cs_state-error
                       ELSE z2ui5_cl_cci_hall_3d=>cs_state-none ).

  ENDMETHOD.

  METHOD color_of_band.

    result = SWITCH #( band
                       WHEN cs_band-low    THEN cs_color-low
                       WHEN cs_band-medium THEN cs_color-medium
                       WHEN cs_band-full   THEN cs_color-full
                       ELSE cs_color-blocked ).

  ENDMETHOD.

  METHOD percent_text.

    DATA lv_percent TYPE i.

    lv_percent = round( val = share * 100
                        dec = 0 ).
    result = |{ lv_percent } %|.

  ENDMETHOD.

  METHOD block_text.

    IF tray-putaway_block = abap_true AND tray-removal_block = abap_true.
      result = `Putaway and removal block`.
    ELSEIF tray-putaway_block = abap_true.
      result = `Putaway block`.
    ELSEIF tray-removal_block = abap_true.
      result = `Removal block`.
    ENDIF.

  ENDMETHOD.

  METHOD aisles.

    LOOP AT trays INTO DATA(ls_tray).
      IF NOT line_exists( result[ table_line = ls_tray-aisle ] ).
        INSERT ls_tray-aisle INTO TABLE result.
      ENDIF.
    ENDLOOP.
    SORT result.

  ENDMETHOD.

  METHOD boxes.

    DATA lv_row   TYPE i.
    DATA lv_stack TYPE i.
    DATA lv_level TYPE i.

    " the rack rows one behind the other, the first at the front
    DATA(lt_aisle) = aisles( trays ).

    LOOP AT trays INTO DATA(ls_tray).
      IF aisle IS NOT INITIAL AND ls_tray-aisle <> aisle.
        CONTINUE.
      ENDIF.
      lv_row = line_index( lt_aisle[ table_line = ls_tray-aisle ] ).
      IF aisle IS NOT INITIAL.
        lv_row = 1.
      ENDIF.
      " a stack or level that is not a number stands at the first place
      lv_stack = COND #( WHEN ls_tray-stack CO `0123456789` THEN ls_tray-stack ELSE 1 ).
      lv_level = COND #( WHEN ls_tray-level CO `0123456789` THEN ls_tray-level ELSE 1 ).

      DATA(lv_band)  = band_of( ls_tray ).
      DATA(lv_share) = share_of( ls_tray ).
      DATA(lv_info)  = |{ percent_text( lv_share ) } occupied, { ls_tray-units } HU|.
      IF lv_band = cs_band-blocked.
        lv_info = |{ block_text( ls_tray ) } - { lv_info }|.
      ENDIF.

      INSERT VALUE #( key       = ls_tray-bin
                      x         = ( lv_stack - 1 ) * c_bay_width + ( c_bay_width - c_tray_width ) / 2
                      y         = ( lv_row - 1 ) * ( c_tray_depth + c_gangway )
                      width     = c_tray_width
                      depth     = c_tray_depth
                      height    = c_tray_height
                      elevation = ( lv_level - 1 ) * c_level_pitch
                      " a blocked tray is grey as a whole, an empty one has a green floor
                      fill      = COND z2ui5_cl_cci_hall_3d=>ty_number(
                                      WHEN lv_band = cs_band-blocked THEN 1
                                      ELSE nmax( val1 = c_fill_min
                                                 val2 = nmin( val1 = lv_share
                                                              val2 = 1 ) ) )
                      state     = state_of_band( lv_band )
                      color     = color_of_band( lv_band )
                      title     = |Shelf { ls_tray-bin }|
                      text      = |Rack row { ls_tray-aisle }, compartment { ls_tray-stack }, level { ls_tray-level }|
                      info      = lv_info ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD legend.

    result = VALUE #( ( band = cs_band-low     text = `empty or little (below 50 %)` )
                      ( band = cs_band-medium  text = `medium (50 to 89 %)` )
                      ( band = cs_band-full    text = `full (from 90 %)` )
                      ( band = cs_band-blocked text = `blocked` ) ).
    LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_legend>).
      <ls_legend>-state = state_of_band( <ls_legend>-band ).
      <ls_legend>-color = color_of_band( <ls_legend>-band ).
    ENDLOOP.

    LOOP AT trays INTO DATA(ls_tray).
      IF aisle IS NOT INITIAL AND ls_tray-aisle <> aisle.
        CONTINUE.
      ENDIF.
      DATA(lv_band) = band_of( ls_tray ).
      ASSIGN result[ band = lv_band ] TO <ls_legend>.
      IF sy-subrc = 0.
        <ls_legend>-count = <ls_legend>-count + 1.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD carriers.

    " handling units first, in their order, then the loose stock
    DATA(lt_content) = contents.
    SORT lt_content BY handling_unit DESCENDING product batch.
    LOOP AT lt_content INTO DATA(ls_content) WHERE bin = tray-bin.
      DATA(lv_key) = COND string( WHEN ls_content-handling_unit IS INITIAL THEN `LOOSE` ELSE ls_content-handling_unit ).
      ASSIGN result[ key = lv_key ] TO FIELD-SYMBOL(<ls_carrier>).
      IF sy-subrc <> 0.
        INSERT VALUE #( key           = lv_key
                        handling_unit = ls_content-handling_unit ) INTO TABLE result ASSIGNING <ls_carrier>.
      ENDIF.
      " a weight or volume in another unit than the capacity is not added
      IF ls_content-weight_unit = tray-weight_unit OR tray-weight_unit IS INITIAL.
        <ls_carrier>-weight = <ls_carrier>-weight + ls_content-weight.
      ENDIF.
      IF ls_content-volume_unit = tray-volume_unit OR tray-volume_unit IS INITIAL.
        <ls_carrier>-volume = <ls_carrier>-volume + ls_content-volume.
      ENDIF.
      IF NOT line_exists( <ls_carrier>-products[ table_line = ls_content-product ] ).
        INSERT ls_content-product INTO TABLE <ls_carrier>-products.
      ENDIF.
      DATA(lv_quantity) = amount_text( amount = ls_content-quantity
                                       unit   = ls_content-unit ).
      <ls_carrier>-quantity = COND #( WHEN <ls_carrier>-quantity IS INITIAL THEN lv_quantity
                                      ELSE |{ <ls_carrier>-quantity }, { lv_quantity }| ).
    ENDLOOP.

    " the loose stock goes to the right
    READ TABLE result INTO DATA(ls_loose) WITH KEY key = `LOOSE`.
    IF sy-subrc = 0.
      DELETE result WHERE key = `LOOSE`.
      INSERT ls_loose INTO TABLE result.
    ENDIF.

    DATA(lv_positions) = positions_of( tray     = tray
                                       carriers = result ).
    LOOP AT result ASSIGNING <ls_carrier>.
      <ls_carrier>-position = sy-tabix.
      " the capacity of a position is the capacity of the bin, shared
      <ls_carrier>-share = share_against( weight     = <ls_carrier>-weight
                                          max_weight = tray-max_weight / lv_positions
                                          volume     = <ls_carrier>-volume
                                          max_volume = tray-max_volume / lv_positions ).
    ENDLOOP.

  ENDMETHOD.

  METHOD positions_of.

    result = nmax( val1 = tray-max_units
                   val2 = lines( carriers ) ).
    result = nmax( val1 = result
                   val2 = 1 ).

  ENDMETHOD.

  METHOD plan_items.

    DATA(lv_positions) = positions_of( tray     = tray
                                       carriers = carriers ).
    DATA(lv_width) = ( c_plan_width - ( lv_positions + 1 ) * c_plan_gap ) / lv_positions.
    DATA(lv_blocked) = xsdbool( band_of( tray ) = cs_band-blocked ).

    DO lv_positions TIMES.
      DATA(lv_position) = sy-index.
      DATA(ls_item) = VALUE z2ui5_cl_cci_floor_plan=>ty_s_item(
                                x       = c_plan_gap + ( lv_position - 1 ) * ( lv_width + c_plan_gap )
                                y       = c_plan_gap
                                width   = lv_width
                                height  = c_plan_depth - 2 * c_plan_gap
                                dir     = z2ui5_cl_cci_floor_plan=>cs_dir-up
                                blocked = lv_blocked ).
      READ TABLE carriers INTO DATA(ls_carrier) WITH KEY position = lv_position.
      IF sy-subrc = 0.
        DATA(lv_product) = ls_carrier-products[ 1 ].
        IF lines( ls_carrier-products ) > 1.
          lv_product = |{ lv_product } and { lines( ls_carrier-products ) - 1 } more|.
        ENDIF.
        ls_item-key   = ls_carrier-key.
        ls_item-title = COND #( WHEN ls_carrier-handling_unit IS INITIAL THEN `loose`
                                ELSE |HU { ls_carrier-handling_unit }| ).
        ls_item-text  = lv_product.
        " the share of the whole tray, as in the table
        ls_item-info  = |{ ls_carrier-quantity } - { percent_text( CONV #( ls_carrier-share / lv_positions ) ) } of the shelf|.
        ls_item-fill  = nmin( val1 = ls_carrier-share
                              val2 = 1 ).
        ls_item-state = state_of_band( band_of_share( ls_carrier-share ) ).
        ls_item-color = color_of_band( band_of_share( ls_carrier-share ) ).
      ELSE.
        ls_item-key      = |FREE-{ lv_position }|.
        ls_item-title    = `free`.
        ls_item-text     = |Position { lv_position }|.
        ls_item-disabled = abap_true.
      ENDIF.
      IF lv_blocked = abap_true.
        ls_item-color = cs_color-blocked.
      ENDIF.
      INSERT ls_item INTO TABLE result.
    ENDDO.

  ENDMETHOD.

  METHOD plan_areas.

    result = VALUE #( ( key    = tray-bin
                        x      = 0
                        y      = 0
                        width  = c_plan_width
                        height = c_plan_depth
                        title  = |Shelf { tray-bin } from above| ) ).

  ENDMETHOD.

  METHOD rows.

    DATA lv_share    TYPE ty_share.
    DATA lv_position TYPE string.

    LOOP AT contents INTO DATA(ls_content) WHERE bin = tray-bin.
      DATA(lv_key) = COND string( WHEN ls_content-handling_unit IS INITIAL THEN `LOOSE` ELSE ls_content-handling_unit ).
      CLEAR: lv_share, lv_position.
      READ TABLE carriers INTO DATA(ls_carrier) WITH KEY key = lv_key.
      IF sy-subrc = 0.
        lv_position = |{ ls_carrier-position }|.
      ENDIF.
      IF ( ls_content-weight_unit = tray-weight_unit OR tray-weight_unit IS INITIAL )
         AND ( ls_content-volume_unit = tray-volume_unit OR tray-volume_unit IS INITIAL ).
        lv_share = share_against( weight     = ls_content-weight
                                  max_weight = tray-max_weight
                                  volume     = ls_content-volume
                                  max_volume = tray-max_volume ).
      ENDIF.
      INSERT VALUE #( position      = lv_position
                      handling_unit = COND #( WHEN ls_content-handling_unit IS INITIAL THEN `loose`
                                              ELSE ls_content-handling_unit )
                      product       = ls_content-product
                      description   = ls_content-description
                      batch         = ls_content-batch
                      stock_type    = zcerp_cl_ewm_stk_app=>stock_type_text( ls_content-stock_type )
                      quantity      = amount_text( amount = ls_content-quantity
                                                   unit   = ls_content-unit )
                      weight        = amount_text( amount = ls_content-weight
                                                   unit   = ls_content-weight_unit )
                      volume        = amount_text( amount = ls_content-volume
                                                   unit   = ls_content-volume_unit )
                      share         = COND #( WHEN tray-max_weight > 0 OR tray-max_volume > 0
                                              THEN percent_text( lv_share ) ) ) INTO TABLE result.
    ENDLOOP.
    SORT result BY position handling_unit product batch.

  ENDMETHOD.

  METHOD amount_text.

    IF unit IS INITIAL AND amount IS INITIAL.
      RETURN.
    ENDIF.
    result = condense( |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( amount ) } { unit }| ).

  ENDMETHOD.

ENDCLASS.
