" What the organization chart draws, under ABAP Unit. The screen itself is
" run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS nodes_of_the_tree   FOR TESTING RAISING cx_static_check.
    METHODS plant_without_owner FOR TESTING RAISING cx_static_check.
    METHODS groups_folded       FOR TESTING RAISING cx_static_check.
    METHODS find_a_box          FOR TESTING RAISING cx_static_check.
    METHODS details_of_a_box    FOR TESTING RAISING cx_static_check.
    METHODS users_of_the_system FOR TESTING RAISING cx_static_check.

    METHODS org
      RETURNING
        VALUE(result) TYPE zcerp_cl_99_org_app=>ty_s_org.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD org.

    result = VALUE #(
        companies  = VALUE #( ( company = `1000` name = `Entity 001` city = `Kassel` country = `DE` currency = `EUR` ) )
        plants     = VALUE #( ( plant = `1000` name = `Plant Kassel` company = `1000` )
                              ( plant = `3000` name = `Plant without valuation` ) )
        locations  = VALUE #( ( plant = `1000` location = `0001` name = `Main warehouse` warehouse = `W100` )
                              ( plant = `1000` location = `0002` name = `Finished goods` warehouse = `W100` )
                              ( plant = `3000` location = `0001` name = `Main warehouse` ) )
        warehouses = VALUE #( ( warehouse = `W100` name = `Central warehouse` ) )
        resources  = VALUE #( warehouse = `W100`
                              ( resource = `FS01` type = `FORK` group = `G1` queue = `INBOUND` user = `WORKER01` )
                              ( resource = `FS02` type = `FORK` group = `G1` queue = `INBOUND` )
                              ( resource = `RF01` type = `HAND` group = `G2` queue = `PICK` user = `WORKER02` ) ) ).

  ENDMETHOD.

  METHOD nodes_of_the_tree.

    DATA(lt_node) = zcerp_cl_99_org_app=>nodes_of( org( ) ).

    " top, company code, 2 plants, 3 storage locations, warehouse, 2 groups, 3 resources
    cl_abap_unit_assert=>assert_equals( exp = 13
                                        act = lines( lt_node ) ).
    cl_abap_unit_assert=>assert_equals( exp = `CC:1000`
                                        act = lt_node[ key = `PL:1000` ]-parent ).
    " the warehouse hangs from the plant of the storage locations it manages
    cl_abap_unit_assert=>assert_equals( exp = `PL:1000`
                                        act = lt_node[ key = `WH:W100` ]-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `Storage locations 0001, 0002 - 3 resources`
                                        act = lt_node[ key = `WH:W100` ]-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `RG:W100/G1`
                                        act = lt_node[ key = `RS:W100/FS02` ]-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `1 logged on`
                                        act = lt_node[ key = `RG:W100/G1` ]-unit ).
    " a resource nobody is logged on to is a vacant position
    cl_abap_unit_assert=>assert_true( lt_node[ key = `RS:W100/FS02` ]-vacant ).
    cl_abap_unit_assert=>assert_equals( exp = `WORKER01`
                                        act = lt_node[ key = `RS:W100/FS01` ]-name ).
    cl_abap_unit_assert=>assert_equals( exp = `Inventory management`
                                        act = lt_node[ key = `SL:3000/0001` ]-unit ).

  ENDMETHOD.

  METHOD plant_without_owner.

    DATA(lt_node) = zcerp_cl_99_org_app=>nodes_of( org( ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_99_org_app=>c_root
                                        act = lt_node[ key = `PL:3000` ]-parent ).

  ENDMETHOD.

  METHOD groups_folded.

    cl_abap_unit_assert=>assert_equals(
        exp = `RG:W100/G1,RG:W100/G2`
        act = zcerp_cl_99_org_app=>groups_of( zcerp_cl_99_org_app=>nodes_of( org( ) ) ) ).

  ENDMETHOD.

  METHOD find_a_box.

    DATA(lt_node) = zcerp_cl_99_org_app=>nodes_of( org( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `RS:W100/RF01`
                                        act = zcerp_cl_99_org_app=>node_find( nodes = lt_node
                                                                         text  = ` worker02 ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `SL:1000/0002`
                                        act = zcerp_cl_99_org_app=>node_find( nodes = lt_node
                                                                         text  = `finished goods` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_org_app=>node_find( nodes = lt_node
                                                                    text  = `nowhere` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_org_app=>node_find( nodes = lt_node
                                                                    text  = `` ) ).

  ENDMETHOD.

  METHOD details_of_a_box.

    DATA(lt_detail) = zcerp_cl_99_org_app=>details_of( key = `WH:W100`
                                                       org = org( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `3, 2 of them logged on`
                                        act = lt_detail[ label = `Resources` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `1000/0001; 1000/0002`
                                        act = lt_detail[ label = `Plant / storage location` ]-value ).

    lt_detail = zcerp_cl_99_org_app=>details_of( key = `RS:W100/FS02`
                                                 org = org( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `not logged on`
                                        act = lt_detail[ label = `User` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `Forklift`
                                        act = lt_detail[ label = `Type` ]-value ).

    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_org_app=>details_of( key = `XX`
                                                                          org = org( ) ) ).

  ENDMETHOD.

  METHOD users_of_the_system.

    DATA(ls_org) = org( ).
    ls_org-users = VALUE #( ( user = `CLERK01`  name = `User 01` )
                            ( user = `WORKER01` name = `User 05` )
                            ( user = `WORKER02` ) ).
    DATA(lt_node) = zcerp_cl_99_org_app=>nodes_of( ls_org ).

    " the resource shows the name of its user, a user without name stays the user
    cl_abap_unit_assert=>assert_equals( exp = `User 05`
                                        act = lt_node[ key = `RS:W100/FS01` ]-name ).
    cl_abap_unit_assert=>assert_equals( exp = `WORKER02`
                                        act = lt_node[ key = `RS:W100/RF01` ]-name ).
    " the one user logged on nowhere hangs from the box of the users, folded
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_99_org_app=>c_users
                                        act = lt_node[ key = `US:CLERK01` ]-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `User 01`
                                        act = lt_node[ key = `US:CLERK01` ]-name ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_node[ key = `US:WORKER01` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `RG:W100/G1,RG:W100/G2,UG:`
                                        act = zcerp_cl_99_org_app=>groups_of( lt_node ) ).
    DATA(lt_detail) = zcerp_cl_99_org_app=>details_of( key = zcerp_cl_99_org_app=>c_users
                                                       org = ls_org ).
    cl_abap_unit_assert=>assert_equals( exp = `User 01`
                                        act = lt_detail[ 1 ]-value ).

  ENDMETHOD.

ENDCLASS.
