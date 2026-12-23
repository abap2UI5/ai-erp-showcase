" The menus under ABAP Unit: how the menu of a user is put together from his
" own entries and those of his roles, and the sample data.

CLASS ltcl_menu DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS setup.
    METHODS own_entry_wins        FOR TESTING RAISING cx_static_check.
    METHODS hidden_by_every_role  FOR TESTING RAISING cx_static_check.
    METHODS other_roles_ignored   FOR TESTING RAISING cx_static_check.
    METHODS sample_menu_of_a_user FOR TESTING RAISING cx_static_check.
    METHODS sample_save_and_reset FOR TESTING RAISING cx_static_check.

    METHODS entries
      RETURNING
        VALUE(result) TYPE zcerp_if_99_menu_source=>ty_t_entry.

ENDCLASS.


CLASS ltcl_menu IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD entries.

    result = VALUE #( ( scope = `R` scope_id = `Z_A` item = `CO` hidden = abap_true )
                      ( scope = `R` scope_id = `Z_B` item = `CO` hidden = abap_true )
                      ( scope = `R` scope_id = `Z_A` item = `PM` hidden = abap_true )
                      ( scope = `R` scope_id = `Z_B` item = `PM` favorite = abap_true position = 3 )
                      ( scope = `R` scope_id = `Z_A` item = `APP1` favorite = abap_true position = 5 )
                      ( scope = `R` scope_id = `Z_C` item = `SD` hidden = abap_true )
                      ( scope = `U` scope_id = `WORKER01` item = `CO` hidden = abap_false position = 1 )
                      ( scope = `U` scope_id = `WORKER02` item = `MM` hidden = abap_true ) ).

  ENDMETHOD.

  METHOD own_entry_wins.

    DATA(lt_menu) = zcerp_cl_99_menu_source_live=>merge( entries = entries( )
                                                         user    = `WORKER01`
                                                         roles   = VALUE #( ( key = `Z_A` ) ( key = `Z_B` ) ) ).

    DATA(ls_co) = lt_menu[ item = `CO` ].
    cl_abap_unit_assert=>assert_false( ls_co-hidden ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_co-position ).

  ENDMETHOD.

  METHOD hidden_by_every_role.

    DATA(lt_menu) = zcerp_cl_99_menu_source_live=>merge( entries = entries( )
                                                         user    = `WORKER03`
                                                         roles   = VALUE #( ( key = `Z_A` ) ( key = `Z_B` ) ) ).

    " both roles hide CO; PM only one of them - the other one shows it, as favourite
    cl_abap_unit_assert=>assert_true( lt_menu[ item = `CO` ]-hidden ).
    cl_abap_unit_assert=>assert_false( lt_menu[ item = `PM` ]-hidden ).
    cl_abap_unit_assert=>assert_true( lt_menu[ item = `PM` ]-favorite ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_menu[ item = `PM` ]-position ).
    cl_abap_unit_assert=>assert_true( lt_menu[ item = `APP1` ]-favorite ).

  ENDMETHOD.

  METHOD other_roles_ignored.

    DATA(lt_menu) = zcerp_cl_99_menu_source_live=>merge( entries = entries( )
                                                         user    = `WORKER03`
                                                         roles   = VALUE #( ( key = `Z_A` ) ) ).

    " Z_C and the entries of other users do not count
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_menu[ item = `SD` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_menu[ item = `MM` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_menu ) ).

  ENDMETHOD.

  METHOD sample_menu_of_a_user.

    DATA(li_source) = CAST zcerp_if_99_menu_source( NEW zcerp_cl_99_menu_source_live( ) ).

    li_source->menu_of_user( EXPORTING user     = `WORKER05`
                             IMPORTING entries  = DATA(lt_menu)
                                       messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " the demo shows every module: nothing hidden, the warehouse cockpit first
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_menu[ hidden = abap_true ] ) ) ).
    cl_abap_unit_assert=>assert_true( lt_menu[ item = `ZCERP_CL_EWM_WHM_APP` ]-favorite ).

    li_source->users_read( IMPORTING users = DATA(lt_user) ).
    cl_abap_unit_assert=>assert_equals( exp = `User 09`
                                        act = lt_user[ key = `WORKER05` ]-text ).

  ENDMETHOD.

  METHOD sample_save_and_reset.

    DATA(li_source) = CAST zcerp_if_99_menu_source( NEW zcerp_cl_99_menu_source_live( ) ).

    li_source->entries_save( EXPORTING scope    = `U`
                                       scope_id = `worker05`
                                       entries  = VALUE #( ( item = `CO` hidden = abap_true ) )
                             IMPORTING error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    li_source->menu_of_user( EXPORTING user    = `WORKER05`
                             IMPORTING entries = DATA(lt_menu) ).
    cl_abap_unit_assert=>assert_true( lt_menu[ item = `CO` ]-hidden ).

    " an empty menu deletes it: the role holds again, which hides nothing
    li_source->entries_save( EXPORTING scope    = `U`
                                       scope_id = `WORKER05`
                                       entries  = VALUE #( ) ).
    li_source->menu_of_user( EXPORTING user    = `WORKER05`
                             IMPORTING entries = lt_menu ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_menu[ item = `CO` hidden = abap_true ] ) ) ).

    " without a user or role nothing is saved
    li_source->entries_save( EXPORTING scope    = `U`
                                       scope_id = ``
                                       entries  = VALUE #( )
                             IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
