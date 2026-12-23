" The menu maintenance under ABAP Unit: the rows of the catalogue and the
" entries that come back from them.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS item_of_built_and_planned FOR TESTING RAISING cx_static_check.
    METHODS rows_with_the_menu        FOR TESTING RAISING cx_static_check.
    METHODS entries_only_changes      FOR TESTING RAISING cx_static_check.
    METHODS position_not_a_number     FOR TESTING RAISING cx_static_check.
    METHODS text_to_compare           FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD item_of_built_and_planned.

    cl_abap_unit_assert=>assert_equals(
        exp = `ZCERP_CL_99_ORG_APP`
        act = zcerp_cl_99_menu_app=>item_of( VALUE #( module = `UTIL` title = `X` class = `zcerp_cl_99_org_app` ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `EWM/Goods issue`
        act = zcerp_cl_99_menu_app=>item_of( VALUE #( module = `EWM` title = `Goods issue` ) ) ).

  ENDMETHOD.

  METHOD rows_with_the_menu.

    DATA(lt_row) = zcerp_cl_99_menu_app=>rows_of(
        entries  = VALUE #( scope = `R` scope_id = `Z_A`
                            ( item = `CO` hidden = abap_true )
                            ( item = `ZCERP_CL_99_ORG_APP` favorite = abap_true position = 2 ) )
        scope    = `R`
        scope_id = `Z_A` ).

    " every module and every app of the catalogue
    cl_abap_unit_assert=>assert_equals( exp = lines( zcerp_cl_99_app_catalog=>modules( ) ) +
                                              lines( zcerp_cl_99_app_catalog=>apps( ) )
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_false( lt_row[ item = `CO` ]-visible ).
    cl_abap_unit_assert=>assert_true( lt_row[ item = `SD` ]-visible ).
    DATA(ls_org) = lt_row[ item = `ZCERP_CL_99_ORG_APP` ].
    cl_abap_unit_assert=>assert_true( ls_org-favorite ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = ls_org-position ).

  ENDMETHOD.

  METHOD entries_only_changes.

    DATA(lt_row) = zcerp_cl_99_menu_app=>rows_of( entries  = VALUE #( )
                                                  scope    = `U`
                                                  scope_id = `WORKER01` ).
    lt_row[ item = `PM` ]-visible = abap_false.
    lt_row[ item = `ZCERP_CL_99_ORG_APP` ]-favorite = abap_true.
    " a module is no favourite
    lt_row[ item = `SD` ]-favorite = abap_true.

    zcerp_cl_99_menu_app=>entries_of( EXPORTING rows    = lt_row
                                      IMPORTING entries = DATA(lt_entry)
                                                invalid = DATA(lt_invalid) ).

    cl_abap_unit_assert=>assert_initial( lt_invalid ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_entry ) ).
    cl_abap_unit_assert=>assert_true( lt_entry[ item = `PM` ]-hidden ).
    cl_abap_unit_assert=>assert_true( lt_entry[ item = `ZCERP_CL_99_ORG_APP` ]-favorite ).

  ENDMETHOD.

  METHOD position_not_a_number.

    DATA(lt_row) = zcerp_cl_99_menu_app=>rows_of( entries  = VALUE #( )
                                                  scope    = `U`
                                                  scope_id = `WORKER01` ).
    lt_row[ item = `ZCERP_CL_99_ORG_APP` ]-position = `two`.

    zcerp_cl_99_menu_app=>entries_of( EXPORTING rows    = lt_row
                                      IMPORTING invalid = DATA(lt_invalid) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Organizational structure` ) )
                                        act = lt_invalid ).

  ENDMETHOD.

  METHOD text_to_compare.

    " the catalogue alone: nothing differs, nothing to compare
    DATA(lt_row) = zcerp_cl_99_menu_app=>rows_of( entries  = VALUE #( )
                                                  scope    = `U`
                                                  scope_id = `WORKER01` ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_menu_app=>menu_text( lt_row ) ).

    " one line per row that differs, in the order of the catalogue - a module
    " is hidden only, its favourite flag and position do not count
    lt_row[ item = `ZCERP_CL_99_ORG_APP` ]-favorite = abap_true.
    lt_row[ item = `ZCERP_CL_99_ORG_APP` ]-position = ` 2 `.
    lt_row[ item = `PM` ]-visible = abap_false.
    lt_row[ item = `PM` ]-favorite = abap_true.
    lt_row[ item = `PM` ]-position = `1`.
    cl_abap_unit_assert=>assert_equals(
        exp = concat_lines_of( table = VALUE string_table( ( `PM - Plant Maintenance: hidden` )
                                                           ( `UTIL - Organizational structure: favorite, position 2` ) )
                               sep   = cl_abap_char_utilities=>newline )
        act = zcerp_cl_99_menu_app=>menu_text( lt_row ) ).

  ENDMETHOD.

ENDCLASS.
