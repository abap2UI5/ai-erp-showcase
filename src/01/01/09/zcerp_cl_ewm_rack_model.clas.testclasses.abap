" What the high-bay rack calculates: fill levels, colours, the rack in 3D, a
" tray from above and its table - on trays made up here.

CLASS ltcl_model DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    "! A tray of 1000 kg and 1.2 m3 for two pallets
    METHODS tray
      IMPORTING
        bin           TYPE string DEFAULT `03-03-01`
        weight        TYPE zcerp_if_ewm_rack_source=>ty_amount DEFAULT 0
        volume        TYPE zcerp_if_ewm_rack_source=>ty_amount DEFAULT 0
        units         TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_rack_source=>ty_s_tray.

    METHODS share_larger_of_weight_volume FOR TESTING RAISING cx_static_check.
    METHODS share_by_units                FOR TESTING RAISING cx_static_check.
    METHODS bands                         FOR TESTING RAISING cx_static_check.
    METHODS blocked_is_grey               FOR TESTING RAISING cx_static_check.
    METHODS boxes_stand_in_rows           FOR TESTING RAISING cx_static_check.
    METHODS boxes_of_one_aisle            FOR TESTING RAISING cx_static_check.
    METHODS legend_counts                 FOR TESTING RAISING cx_static_check.
    METHODS carriers_hu_then_loose        FOR TESTING RAISING cx_static_check.
    METHODS plan_has_free_positions       FOR TESTING RAISING cx_static_check.
    METHODS rows_by_position              FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_model IMPLEMENTATION.

  METHOD tray.

    DATA(lv_bin) = bin.
    result = VALUE #( bin          = lv_bin
                      storage_type = `0010`
                      aisle        = substring( val = lv_bin len = 2 )
                      stack        = substring( val = lv_bin off = 3 len = 2 )
                      level        = substring( val = lv_bin off = 6 len = 2 )
                      max_weight   = 1000
                      weight       = weight
                      weight_unit  = `KG`
                      max_volume   = '1.2'
                      volume       = volume
                      volume_unit  = `M3`
                      max_units    = 2
                      units        = units ).

  ENDMETHOD.

  METHOD share_larger_of_weight_volume.

    " 170 kg of 1000, 0.96 m3 of 1.2: the volume decides
    cl_abap_unit_assert=>assert_equals( exp = '0.8'
                                        act = zcerp_cl_ewm_rack_model=>share_of( tray( weight = 170
                                                                                       volume = '0.96' ) ) ).
    " heavy and small: the weight decides
    cl_abap_unit_assert=>assert_equals( exp = '0.92'
                                        act = zcerp_cl_ewm_rack_model=>share_of( tray( weight = 920
                                                                                       volume = '0.3' ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_ewm_rack_model=>share_of( tray( ) ) ).

  ENDMETHOD.

  METHOD share_by_units.

    " no capacity in weight or volume: the handling units against what fits
    DATA(ls_tray) = tray( units = 1 ).
    CLEAR: ls_tray-max_weight, ls_tray-max_volume.
    cl_abap_unit_assert=>assert_equals( exp = '0.5'
                                        act = zcerp_cl_ewm_rack_model=>share_of( ls_tray ) ).
    CLEAR ls_tray-max_units.
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_ewm_rack_model=>share_of( ls_tray ) ).

  ENDMETHOD.

  METHOD bands.

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_band-low
                                        act = zcerp_cl_ewm_rack_model=>band_of_share( '0.499' ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_band-medium
                                        act = zcerp_cl_ewm_rack_model=>band_of_share( '0.5' ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_band-medium
                                        act = zcerp_cl_ewm_rack_model=>band_of_share( '0.899' ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_band-full
                                        act = zcerp_cl_ewm_rack_model=>band_of_share( '0.9' ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_band-full
                                        act = zcerp_cl_ewm_rack_model=>band_of_share( '1.3' ) ).
    cl_abap_unit_assert=>assert_equals( exp = `96 %`
                                        act = zcerp_cl_ewm_rack_model=>percent_text( '0.957' ) ).

  ENDMETHOD.

  METHOD blocked_is_grey.

    DATA(ls_tray) = tray( weight = 950 ).
    ls_tray-removal_block = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_band-blocked
                                        act = zcerp_cl_ewm_rack_model=>band_of( ls_tray ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Removal block`
                                        act = zcerp_cl_ewm_rack_model=>block_text( ls_tray ) ).
    ls_tray-putaway_block = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = `Putaway and removal block`
                                        act = zcerp_cl_ewm_rack_model=>block_text( ls_tray ) ).

    DATA(lt_box) = zcerp_cl_ewm_rack_model=>boxes( VALUE #( ( ls_tray ) ) ).
    DATA(ls_box) = lt_box[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_color-blocked
                                        act = ls_box-color ).
    " grey as a whole
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_box-fill ).
    cl_abap_unit_assert=>assert_equals( exp = `Putaway and removal block - 95 % occupied, 0 HU`
                                        act = ls_box-info ).

  ENDMETHOD.

  METHOD boxes_stand_in_rows.

    DATA(lt_box) = zcerp_cl_ewm_rack_model=>boxes( VALUE #( ( tray( bin = `01-01-01` ) )
                                                            ( tray( bin    = `01-03-02`
                                                                    weight = 600 ) )
                                                            ( tray( bin    = `02-01-03`
                                                                    weight = 950 ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_box ) ).

    " the first tray: front row, first stack, on the floor
    DATA(ls_box) = lt_box[ key = `01-01-01` ].
    cl_abap_unit_assert=>assert_equals( exp = '0.1'
                                        act = ls_box-x ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_box-y ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_box-elevation ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_color-low
                                        act = ls_box-color ).
    " empty: a green floor
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>c_fill_min
                                        act = ls_box-fill ).

    " third stack, second level
    ls_box = lt_box[ key = `01-03-02` ].
    cl_abap_unit_assert=>assert_equals( exp = '5.7'
                                        act = ls_box-x ).
    cl_abap_unit_assert=>assert_equals( exp = '1.6'
                                        act = ls_box-elevation ).
    cl_abap_unit_assert=>assert_equals( exp = '0.6'
                                        act = ls_box-fill ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_hall_3d=>cs_state-warning
                                        act = ls_box-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Rack row 01, compartment 03, level 02`
                                        act = ls_box-text ).

    " the second row behind the first, the third level
    ls_box = lt_box[ key = `02-01-03` ].
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_box-y ).
    cl_abap_unit_assert=>assert_equals( exp = '3.2'
                                        act = ls_box-elevation ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_color-full
                                        act = ls_box-color ).

  ENDMETHOD.

  METHOD boxes_of_one_aisle.

    DATA(lt_box) = zcerp_cl_ewm_rack_model=>boxes( trays = VALUE #( ( tray( bin = `01-01-01` ) )
                                                                     ( tray( bin = `02-01-01` ) ) )
                                                   aisle = `02` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_box ) ).
    " alone, the row stands at the front
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lt_box[ 1 ]-y ).

  ENDMETHOD.

  METHOD legend_counts.

    DATA(ls_blocked) = tray( bin = `01-02-01` ).
    ls_blocked-putaway_block = abap_true.
    DATA(lt_legend) = zcerp_cl_ewm_rack_model=>legend( VALUE #( ( tray( bin = `01-01-01` ) )
                                                                ( tray( bin    = `01-01-02`
                                                                        weight = 100 ) )
                                                                ( tray( bin    = `01-01-03`
                                                                        weight = 990 ) )
                                                                ( ls_blocked ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_legend ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_legend[ band = zcerp_cl_ewm_rack_model=>cs_band-low ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lt_legend[ band = zcerp_cl_ewm_rack_model=>cs_band-medium ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_legend[ band = zcerp_cl_ewm_rack_model=>cs_band-full ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_legend[ band = zcerp_cl_ewm_rack_model=>cs_band-blocked ]-count ).

  ENDMETHOD.

  METHOD carriers_hu_then_loose.

    DATA(ls_tray) = tray( bin    = `04-06-03`
                          weight = 400
                          volume = '0.6'
                          units  = 1 ).
    DATA(lt_content) = VALUE zcerp_if_ewm_rack_source=>ty_t_content(
        ( bin = `04-06-03` product = `F-900` quantity = 50 unit = `PC` weight = 40 weight_unit = `KG` volume = '0.3' volume_unit = `M3` )
        ( bin = `04-06-03` handling_unit = `900101` product = `S-400` quantity = 2 unit = `PC`
          weight = 170 weight_unit = `KG` volume = '0.3' volume_unit = `M3` )
        ( bin = `04-06-03` handling_unit = `900101` product = `G-600` quantity = 1 unit = `PC`
          weight = 46 weight_unit = `KG` volume = '0.06' volume_unit = `M3` )
        ( bin = `09-09-09` handling_unit = `999999` product = `X` quantity = 1 unit = `PC` ) ).

    DATA(lt_carrier) = zcerp_cl_ewm_rack_model=>carriers( tray     = ls_tray
                                                          contents = lt_content ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_carrier ) ).
    DATA(ls_hu) = lt_carrier[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `900101`
                                        act = ls_hu-key ).
    cl_abap_unit_assert=>assert_equals( exp = 216
                                        act = ls_hu-weight ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_hu-products ) ).
    " a position holds half the tray: 0.36 m3 of 0.6
    cl_abap_unit_assert=>assert_equals( exp = '0.6'
                                        act = ls_hu-share ).
    DATA(ls_loose) = lt_carrier[ 2 ].
    cl_abap_unit_assert=>assert_equals( exp = `LOOSE`
                                        act = ls_loose-key ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_loose-position ).
    cl_abap_unit_assert=>assert_equals( exp = `50 PC`
                                        act = ls_loose-quantity ).

  ENDMETHOD.

  METHOD plan_has_free_positions.

    DATA(ls_tray) = tray( weight = 170
                          volume = '0.96'
                          units  = 1 ).
    DATA(lt_content) = VALUE zcerp_if_ewm_rack_source=>ty_t_content(
        ( bin = `03-03-01` handling_unit = `900101` product = `S-400` quantity = 2 unit = `PC`
          weight = 170 weight_unit = `KG` volume = '0.96' volume_unit = `M3` ) ).
    DATA(lt_carrier) = zcerp_cl_ewm_rack_model=>carriers( tray     = ls_tray
                                                          contents = lt_content ).
    DATA(lt_item) = zcerp_cl_ewm_rack_model=>plan_items( tray     = ls_tray
                                                         carriers = lt_carrier ).

    " two positions side by side: the pallet, full, and a free one
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    DATA(ls_item) = lt_item[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `HU 900101`
                                        act = ls_item-title ).
    cl_abap_unit_assert=>assert_equals( exp = `S-400`
                                        act = ls_item-text ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_item-fill ).
    cl_abap_unit_assert=>assert_equals( exp = `2 PC - 80 % of the shelf`
                                        act = ls_item-info ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_color-full
                                        act = ls_item-color ).
    cl_abap_unit_assert=>assert_equals( exp = 40
                                        act = ls_item-x ).
    cl_abap_unit_assert=>assert_equals( exp = 1240
                                        act = ls_item-width ).
    ls_item = lt_item[ 2 ].
    cl_abap_unit_assert=>assert_equals( exp = `free`
                                        act = ls_item-title ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = ls_item-disabled ).
    cl_abap_unit_assert=>assert_equals( exp = 1320
                                        act = ls_item-x ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( zcerp_cl_ewm_rack_model=>plan_areas( ls_tray ) ) ).

  ENDMETHOD.

  METHOD rows_by_position.

    DATA(ls_tray) = tray( weight = 216
                          volume = '0.36'
                          units  = 1 ).
    DATA(lt_content) = VALUE zcerp_if_ewm_rack_source=>ty_t_content(
        ( bin = `03-03-01` handling_unit = `900101` product = `S-400` description = `Control cabinet`
          stock_type = `F2` quantity = 2 unit = `PC` weight = 170 weight_unit = `KG` volume = '0.3' volume_unit = `M3` )
        ( bin = `03-03-01` product = `F-900` batch = `F2611` stock_type = `Q4` quantity = '12.5' unit = `PC`
          weight = 46 weight_unit = `KG` volume = '0.06' volume_unit = `M3` ) ).
    DATA(lt_row) = zcerp_cl_ewm_rack_model=>rows( tray     = ls_tray
                                                  contents = lt_content
                                                  carriers = zcerp_cl_ewm_rack_model=>carriers( tray     = ls_tray
                                                                                                contents = lt_content ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    DATA(ls_row) = lt_row[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = ls_row-position ).
    cl_abap_unit_assert=>assert_equals( exp = `2 PC`
                                        act = ls_row-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `170 KG`
                                        act = ls_row-weight ).
    cl_abap_unit_assert=>assert_equals( exp = `0,3 M3`
                                        act = ls_row-volume ).
    cl_abap_unit_assert=>assert_equals( exp = `25 %`
                                        act = ls_row-share ).
    cl_abap_unit_assert=>assert_equals( exp = `F2 unrestricted`
                                        act = ls_row-stock_type ).
    ls_row = lt_row[ 2 ].
    cl_abap_unit_assert=>assert_equals( exp = `loose`
                                        act = ls_row-handling_unit ).
    cl_abap_unit_assert=>assert_equals( exp = `12,5 PC`
                                        act = ls_row-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = ls_row-position ).

  ENDMETHOD.

ENDCLASS.
