" What the tray editor calculates: the compartments of a tray as items of the
" grid and back, the name of a new compartment and a free place for it.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS quantities             FOR TESTING RAISING cx_static_check.
    METHODS grid_from_compartments FOR TESTING RAISING cx_static_check.
    METHODS grid_back              FOR TESTING RAISING cx_static_check.
    METHODS next_name              FOR TESTING RAISING cx_static_check.
    METHODS free_place             FOR TESTING RAISING cx_static_check.

    METHODS halves
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_lift_source=>ty_t_compartment.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD halves.

    result = VALUE #( ( bin = `T1` id = `A01` x = 0 y = 0 width = 6 depth = 4 product = `K-110` )
                      ( bin = `T1` id = `A02` x = 6 y = 0 width = 6 depth = 4 product = `K-120` locked = abap_true )
                      ( bin = `T2` id = `A01` x = 0 y = 0 width = 6 depth = 4 ) ).

  ENDMETHOD.

  METHOD grid_from_compartments.

    DATA(lt_item) = zcerp_cl_ewm_lift_tray_app=>grid_items(
                        bin          = `T1`
                        compartments = halves( )
                        stock        = VALUE #( ( bin = `T1` product = `K-110` quantity = 4 ) )
                        selected     = `A02` ).

    " the compartments of the tray asked for, nothing of the other one
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    DATA(ls_a01) = lt_item[ id = `A01` ].
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = ls_a01-w ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_a01-h ).
    cl_abap_unit_assert=>assert_equals( exp = `K-110`
                                        act = ls_a01-info ).
    " goods on it: success - a product without stock: information
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_gridstack=>cs_state-success
                                        act = ls_a01-state ).
    DATA(ls_a02) = lt_item[ id = `A02` ].
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_gridstack=>cs_state-information
                                        act = ls_a02-state ).
    cl_abap_unit_assert=>assert_true( ls_a02-locked ).
    cl_abap_unit_assert=>assert_true( ls_a02-selected ).
    cl_abap_unit_assert=>assert_false( ls_a01-selected ).

    " a free compartment says so
    lt_item = zcerp_cl_ewm_lift_tray_app=>grid_items( bin          = `T2`
                                                      compartments = halves( )
                                                      stock        = VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `free`
                                        act = lt_item[ 1 ]-info ).

  ENDMETHOD.

  METHOD grid_back.

    " A01 dragged to the right and made smaller, A02 (locked) moved as well,
    " and a new one
    DATA(lt_cmp) = zcerp_cl_ewm_lift_tray_app=>grid_apply(
                       bin          = `T1`
                       items        = VALUE #( ( id = `A01` x = 1 y = 1 w = 3 h = 2 )
                                               ( id = `A02` x = 0 y = 0 w = 1 h = 1 )
                                               ( id = `B01` x = 4 y = 0 w = 2 h = 2 ) )
                       compartments = halves( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_cmp ) ).
    DATA(ls_a01) = lt_cmp[ id = `A01` ].
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_a01-x ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_a01-width ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_a01-depth ).
    " what it holds stays with it
    cl_abap_unit_assert=>assert_equals( exp = `K-110`
                                        act = ls_a01-product ).
    " a locked compartment does not move
    DATA(ls_a02) = lt_cmp[ id = `A02` ].
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = ls_a02-x ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = ls_a02-width ).
    " a new one belongs to the tray and is free
    DATA(ls_b01) = lt_cmp[ id = `B01` ].
    cl_abap_unit_assert=>assert_equals( exp = `T1`
                                        act = ls_b01-bin ).
    cl_abap_unit_assert=>assert_initial( ls_b01-product ).

  ENDMETHOD.

  METHOD next_name.

    cl_abap_unit_assert=>assert_equals( exp = `A03`
                                        act = zcerp_cl_ewm_lift_tray_app=>id_next( bin          = `T1`
                                                                                   compartments = halves( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `A01`
                                        act = zcerp_cl_ewm_lift_tray_app=>id_next( bin          = `T3`
                                                                                   compartments = halves( ) ) ).

    " a full first row: the next one starts the second
    DATA(lt_cmp) = VALUE zcerp_if_ewm_lift_source=>ty_t_compartment( ).
    DO 12 TIMES.
      INSERT VALUE #( bin = `T4`
                      id  = |A{ sy-index WIDTH = 2 ALIGN = RIGHT PAD = `0` }| ) INTO TABLE lt_cmp.
    ENDDO.
    cl_abap_unit_assert=>assert_equals( exp = `B01`
                                        act = zcerp_cl_ewm_lift_tray_app=>id_next( bin          = `T4`
                                                                                   compartments = lt_cmp ) ).

  ENDMETHOD.

  METHOD free_place.

    " two halves fill the tray
    zcerp_cl_ewm_lift_tray_app=>place_free( EXPORTING bin          = `T1`
                                                      compartments = halves( )
                                                      width        = 1
                                                      depth        = 1
                                            IMPORTING found        = DATA(lv_found) ).
    cl_abap_unit_assert=>assert_false( lv_found ).

    " one half: the other half is free
    zcerp_cl_ewm_lift_tray_app=>place_free( EXPORTING bin          = `T2`
                                                      compartments = halves( )
                                                      width        = 2
                                                      depth        = 2
                                            IMPORTING x            = DATA(lv_x)
                                                      y            = DATA(lv_y)
                                                      found        = lv_found ).
    cl_abap_unit_assert=>assert_true( lv_found ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lv_x ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lv_y ).

    " larger than the tray
    zcerp_cl_ewm_lift_tray_app=>place_free( EXPORTING bin          = `T3`
                                                      compartments = halves( )
                                                      width        = 13
                                                      depth        = 1
                                            IMPORTING found        = lv_found ).
    cl_abap_unit_assert=>assert_false( lv_found ).

  ENDMETHOD.

  METHOD quantities.

    zcerp_cl_ewm_lift_tray_app=>quantity_of( EXPORTING text     = ` 12 `
                                        IMPORTING quantity = DATA(lv_quantity)
                                                  valid    = DATA(lv_valid) ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lv_quantity ).

    zcerp_cl_ewm_lift_tray_app=>quantity_of( EXPORTING text     = `2.5`
                                        IMPORTING quantity = lv_quantity
                                                  valid    = lv_valid ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_quantity = '2.5' ) ).

    " nothing typed, or not a number: no quantity
    zcerp_cl_ewm_lift_tray_app=>quantity_of( EXPORTING text     = ``
                                        IMPORTING quantity = lv_quantity
                                                  valid    = lv_valid ).
    cl_abap_unit_assert=>assert_false( lv_valid ).
    zcerp_cl_ewm_lift_tray_app=>quantity_of( EXPORTING text     = `12x`
                                        IMPORTING quantity = lv_quantity
                                                  valid    = lv_valid ).
    cl_abap_unit_assert=>assert_false( lv_valid ).
    cl_abap_unit_assert=>assert_initial( lv_quantity ).

  ENDMETHOD.

ENDCLASS.
