" The batch assignment under ABAP Unit: the grid from the components and
" the batch stock, the batches of a component and its state against the
" requirement.

CLASS ltcl_grid DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS components
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_bat_source=>ty_t_component.
    METHODS batches
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_bat_source=>ty_t_batch.

    METHODS grid_lines     FOR TESTING RAISING cx_static_check.
    METHODS state_per_item FOR TESTING RAISING cx_static_check.
    METHODS changed        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_grid IMPLEMENTATION.

  METHOD components.

    result = VALUE #( storage_location = `0001`
      ( item = `1004/1` position = `0010` material = `R-300` quantity = 16 unit = `M` changeable = abap_true )
      ( item = `1004/2` position = `0020` material = `C-200` quantity = 30 unit = `KG` changeable = abap_true )
      ( item = `1001/2` position = `0020` material = `C-200` quantity = '12.5' unit = `KG` batch = `B2024001`
        withdrawn = 5 ) ).

  ENDMETHOD.

  METHOD batches.

    result = VALUE #( material = `C-200`
      ( storage_location = `0001` batch = `B2024001` unrestricted = '212.5' )
      ( storage_location = `0001` batch = `B2024002` unrestricted = 80 quality = '40.25' )
      ( storage_location = `0001` batch = `B2024003` )
      ( storage_location = `0002` batch = `B2024001` unrestricted = 15 ) ).

  ENDMETHOD.

  METHOD grid_lines.

    DATA(lt_cell) = zcerp_cl_pp_bat_app=>cells_build( components = components( )
                                                      batches    = batches( ) ).
    " R-300 has no batches; C-200 of 1004/2 two with stock in 0001; 1001/2 the same two
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_cell ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_cell[ item = `1004/1` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_cell[ batch = `B2024003` ] ) ) ).
    " the own batch carries the requirement
    cl_abap_unit_assert=>assert_equals( exp = '12.5'
                                        act = lt_cell[ item = `1001/2` batch = `B2024001` ]-assigned ).
    cl_abap_unit_assert=>assert_initial( lt_cell[ item = `1004/2` batch = `B2024001` ]-assigned ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_cell[ item = `1001/2` ]-component
                                         exp = `*withdrawn*` ).

  ENDMETHOD.

  METHOD state_per_item.

    DATA(lt_cell) = zcerp_cl_pp_bat_app=>cells_build( components = components( )
                                                      batches    = batches( ) ).
    lt_cell[ item = `1004/2` batch = `B2024001` ]-assigned = 20.
    DATA(lt_row) = zcerp_cl_pp_bat_app=>rows_map( components = components( )
                                                  cells      = lt_cell ).
    cl_abap_unit_assert=>assert_equals( exp = `without batches`
                                        act = lt_row[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 2 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `missing 10 KG`
                                        act = lt_row[ 2 ]-status ).

    lt_cell[ item = `1004/2` batch = `B2024002` ]-assigned = 10.
    lt_row = zcerp_cl_pp_bat_app=>rows_map( components = components( )
                                            cells      = lt_cell ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 2 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( zcerp_cl_pp_bat_app=>splits_get( item  = `1004/2`
                                                                                      cells = lt_cell ) ) ).

    lt_cell[ item = `1004/2` batch = `B2024002` ]-assigned = 15.
    lt_row = zcerp_cl_pp_bat_app=>rows_map( components = components( )
                                            cells      = lt_cell ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_row[ 2 ]-state ).

  ENDMETHOD.

  METHOD changed.

    DATA(lt_component) = components( ).
    DATA(lt_cell) = zcerp_cl_pp_bat_app=>cells_build( components = lt_component
                                                      batches    = batches( ) ).
    " as the system has it
    cl_abap_unit_assert=>assert_false( zcerp_cl_pp_bat_app=>is_changed( component = lt_component[ 2 ]
                                                                        cells     = lt_cell ) ).
    cl_abap_unit_assert=>assert_false( zcerp_cl_pp_bat_app=>is_changed( component = lt_component[ 3 ]
                                                                        cells     = lt_cell ) ).
    lt_cell[ item = `1004/2` batch = `B2024002` ]-assigned = 30.
    cl_abap_unit_assert=>assert_true( zcerp_cl_pp_bat_app=>is_changed( component = lt_component[ 2 ]
                                                                       cells     = lt_cell ) ).
    lt_cell[ item = `1001/2` batch = `B2024002` ]-assigned = 1.
    cl_abap_unit_assert=>assert_true( zcerp_cl_pp_bat_app=>is_changed( component = lt_component[ 3 ]
                                                                       cells     = lt_cell ) ).

  ENDMETHOD.

ENDCLASS.
