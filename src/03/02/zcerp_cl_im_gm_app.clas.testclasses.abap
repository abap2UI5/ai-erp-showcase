" What the free goods movement decides before it posts, under ABAP Unit.
" The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS def
      IMPORTING
        movement_type TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_cl_im_gm_app=>ty_s_movement_def.

    METHODS materials
      RETURNING
        VALUE(result) TYPE zcerp_if_im_gm_source=>ty_t_material.

    METHODS locations
      RETURNING
        VALUE(result) TYPE zcerp_if_im_gm_source=>ty_t_location.

    METHODS defs_complete      FOR TESTING RAISING cx_static_check.
    METHODS columns_per_need   FOR TESTING RAISING cx_static_check.
    METHODS lines_filled       FOR TESTING RAISING cx_static_check.
    METHODS check_issue_ok     FOR TESTING RAISING cx_static_check.
    METHODS check_issue_errors FOR TESTING RAISING cx_static_check.
    METHODS check_transfer     FOR TESTING RAISING cx_static_check.
    METHODS check_empty        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD def.

    DATA(lt_def) = zcerp_cl_im_gm_app=>movement_defs( ).
    result = VALUE #( lt_def[ movement_type = movement_type ] OPTIONAL ).

  ENDMETHOD.

  METHOD materials.

    result = VALUE #( ( material = `V-500` description = `Valve` unit = `PC` )
                      ( material = `C-200` description = `Granules` unit = `KG` batches = abap_true ) ).

  ENDMETHOD.

  METHOD locations.

    result = VALUE #( ( plant = `1000` location = `0001` )
                      ( plant = `1000` location = `0002` )
                      ( plant = `2000` location = `0001` ) ).

  ENDMETHOD.

  METHOD defs_complete.

    DATA(lt_def) = zcerp_cl_im_gm_app=>movement_defs( ).
    cl_abap_unit_assert=>assert_equals( exp = 11
                                        act = lines( lt_def ) ).
    LOOP AT lt_def INTO DATA(ls_def).
      cl_abap_unit_assert=>assert_not_initial( act = ls_def-kind
                                               msg = ls_def-movement_type ).
      cl_abap_unit_assert=>assert_not_initial( act = ls_def-text
                                               msg = ls_def-movement_type ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_im_gm_app=>cs_need-order
                                        act = def( `261` )-need ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_gm_source=>cs_kind-receipt
                                        act = def( `501` )-kind ).

  ENDMETHOD.

  METHOD columns_per_need.

    DATA(lt_column) = zcerp_cl_im_gm_app=>grid_columns( def( `201` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_column[ field = `COST_CENTER` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_column[ field = `ORDER_ID` ] ) ) ).

    lt_column = zcerp_cl_im_gm_app=>grid_columns( def( `301` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_column[ field = `TO_PLANT` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_column[ field = `TO_LOCATION` ] ) ) ).

    lt_column = zcerp_cl_im_gm_app=>grid_columns( def( `322` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_column[ field = `TO_LOCATION` ] ) ) ).
    " the result of the check is the last column, not editable
    DATA(ls_last) = lt_column[ lines( lt_column ) ].
    cl_abap_unit_assert=>assert_equals( exp = `STATUS`
                                        act = ls_last-field ).
    cl_abap_unit_assert=>assert_false( ls_last-editable ).

  ENDMETHOD.

  METHOD lines_filled.

    cl_abap_unit_assert=>assert_equals(
        exp = 2
        act = zcerp_cl_im_gm_app=>lines_filled( VALUE #( ( material = `A` ) ( ) ( quantity = `1` ) ( text = `x` ) ) ) ).

  ENDMETHOD.

  METHOD check_issue_ok.

    DATA(lt_line) = VALUE zcerp_cl_im_gm_app=>ty_t_line(
        ( material = `v-500` quantity = `4` cost_center = `4200` )
        ( )
        ( material = `C-200` quantity = `12.5` batch = `b2024002` cost_center = `4200` location = `0002` ) ).

    zcerp_cl_im_gm_app=>lines_check( EXPORTING movement         = def( `201` )
                                               materials        = materials( )
                                               locations        = locations( )
                                               default_plant    = `1000`
                                               default_location = `0001`
                                     IMPORTING items            = DATA(lt_item)
                                               messages         = DATA(lt_message)
                                     CHANGING  lines            = lt_line ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `V-500`
                                        act = lt_item[ 1 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = lt_item[ 1 ]-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `0001`
                                        act = lt_item[ 1 ]-location ).
    cl_abap_unit_assert=>assert_equals( exp = `4200`
                                        act = lt_item[ 1 ]-cost_center ).
    cl_abap_unit_assert=>assert_equals( exp = '12.5'
                                        act = lt_item[ 2 ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024002`
                                        act = lt_item[ 2 ]-batch ).
    cl_abap_unit_assert=>assert_equals( exp = `0002`
                                        act = lt_item[ 2 ]-location ).
    cl_abap_unit_assert=>assert_equals( exp = `Valve`
                                        act = lt_line[ 1 ]-description ).
    cl_abap_unit_assert=>assert_equals( exp = `OK`
                                        act = lt_line[ 1 ]-status ).

  ENDMETHOD.

  METHOD check_issue_errors.

    DATA(lt_line) = VALUE zcerp_cl_im_gm_app=>ty_t_line(
        ( material = `V-500` quantity = `4` )
        ( material = `C-200` quantity = `-1` cost_center = `4200` )
        ( material = `X-999` quantity = `1` cost_center = `4200` location = `0009` ) ).

    zcerp_cl_im_gm_app=>lines_check( EXPORTING movement         = def( `201` )
                                               materials        = materials( )
                                               locations        = locations( )
                                               default_plant    = `1000`
                                               default_location = `0001`
                                     IMPORTING items            = DATA(lt_item)
                                               messages         = DATA(lt_message)
                                     CHANGING  lines            = lt_line ).

    " one row wrong: nothing to post
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_line[ 1 ]-status
                                         exp = `*cost center missing*` ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_line[ 2 ]-status
                                         exp = `*batch missing*` ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_line[ 2 ]-status
                                         exp = `*greater than 0*` ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_line[ 3 ]-status
                                         exp = `*X-999 does not exist*` ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_line[ 3 ]-status
                                         exp = `*1000/0009 does not exist*` ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_message[ 2 ]
                                         exp = `Row 2:*` ).

  ENDMETHOD.

  METHOD check_transfer.

    DATA(lt_line) = VALUE zcerp_cl_im_gm_app=>ty_t_line(
        ( material = `V-500` quantity = `2` to_location = `0002` )
        ( material = `V-500` quantity = `2` to_location = `0001` ) ).

    zcerp_cl_im_gm_app=>lines_check( EXPORTING movement         = def( `311` )
                                               materials        = materials( )
                                               locations        = locations( )
                                               default_plant    = `1000`
                                               default_location = `0001`
                                     IMPORTING messages         = DATA(lt_message)
                                     CHANGING  lines            = lt_line ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_line[ 2 ]-status
                                         exp = `*are the same*` ).

    " to another plant: the plant is needed
    lt_line = VALUE #( ( material = `V-500` quantity = `2` to_location = `0001` )
                       ( material = `V-500` quantity = `2` to_plant = `2000` to_location = `0001` ) ).
    zcerp_cl_im_gm_app=>lines_check( EXPORTING movement         = def( `301` )
                                               materials        = materials( )
                                               locations        = locations( )
                                               default_plant    = `1000`
                                               default_location = `0001`
                                     IMPORTING items            = DATA(lt_item)
                                               messages         = lt_message
                                     CHANGING  lines            = lt_line ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_line[ 1 ]-status
                                         exp = `*receiving plant missing*` ).
    cl_abap_unit_assert=>assert_initial( lt_item ).

  ENDMETHOD.

  METHOD check_empty.

    DATA(lt_line) = VALUE zcerp_cl_im_gm_app=>ty_t_line( ( ) ( ) ).

    zcerp_cl_im_gm_app=>lines_check( EXPORTING movement  = def( `501` )
                                               materials = materials( )
                                               locations = locations( )
                                     IMPORTING items     = DATA(lt_item)
                                               messages  = DATA(lt_message)
                                     CHANGING  lines     = lt_line ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).

  ENDMETHOD.

ENDCLASS.
