" The hall plan of the resource monitor under ABAP Unit: the state of a
" resource, where bins are drawn and the markers. The ranking by way needs
" the route class of the custom-controls addon, which the unit run does not
" load - it is driven on the test backend.

CLASS ltcl_plan DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS states             FOR TESTING RAISING cx_static_check.
    METHODS bins_with_place    FOR TESTING RAISING cx_static_check.
    METHODS bins_without_place FOR TESTING RAISING cx_static_check.
    METHODS items_name_them    FOR TESTING RAISING cx_static_check.
    METHODS areas_per_type     FOR TESTING RAISING cx_static_check.
    METHODS markers            FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_plan IMPLEMENTATION.

  METHOD states.

    cl_abap_unit_assert=>assert_equals(
        exp = zcerp_cl_ewm_rsrc_plan=>cs_state-off
        act = zcerp_cl_ewm_rsrc_plan=>state_of( VALUE #( resource = `FS01` last_bin = `A` last_minutes = 1 ) ) ).
    " logged on, but nothing confirmed for half an hour - or never
    cl_abap_unit_assert=>assert_equals(
        exp = zcerp_cl_ewm_rsrc_plan=>cs_state-idle
        act = zcerp_cl_ewm_rsrc_plan=>state_of( VALUE #( user = `U` last_bin = `A` last_minutes = 30
                                                         orders = VALUE #( ( `1` ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = zcerp_cl_ewm_rsrc_plan=>cs_state-idle
        act = zcerp_cl_ewm_rsrc_plan=>state_of( VALUE #( user = `U` ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = zcerp_cl_ewm_rsrc_plan=>cs_state-working
        act = zcerp_cl_ewm_rsrc_plan=>state_of( VALUE #( user = `U` last_bin = `A` last_minutes = 29
                                                         orders = VALUE #( ( `1` ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = zcerp_cl_ewm_rsrc_plan=>cs_state-waiting
        act = zcerp_cl_ewm_rsrc_plan=>state_of( VALUE #( user = `U` last_bin = `A` last_minutes = 5 ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Idle`
                                        act = zcerp_cl_ewm_rsrc_plan=>state_text( `Warning` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `not logged on`
                                        act = zcerp_cl_ewm_rsrc_plan=>state_text( `None` ) ).

  ENDMETHOD.

  METHOD bins_with_place.

    DATA(lt_place) = zcerp_cl_ewm_rsrc_plan=>places_of( VALUE #(
        ( bin = `A` storage_type = `0010` x = 10 y = 5 has_position = abap_true ) ) ).

    " the place is the centre of the bin
    cl_abap_unit_assert=>assert_equals( exp = '8.8'
                                        act = lt_place[ 1 ]-x ).
    cl_abap_unit_assert=>assert_equals( exp = '4.2'
                                        act = lt_place[ 1 ]-y ).
    cl_abap_unit_assert=>assert_true( lt_place[ 1 ]-has_position ).

  ENDMETHOD.

  METHOD bins_without_place.

    DATA(lt_place) = zcerp_cl_ewm_rsrc_plan=>places_of( VALUE #(
        ( bin = `A` storage_type = `0010` x = 10 y = 10 has_position = abap_true )
        ( bin = `Z2` storage_type = `0060` )
        ( bin = `Y1` storage_type = `0050` )
        ( bin = `Y2` storage_type = `0050` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_place ) ).
    DATA(ls_y1) = lt_place[ bin = `Y1` ].
    DATA(ls_y2) = lt_place[ bin = `Y2` ].
    DATA(ls_z2) = lt_place[ bin = `Z2` ].
    " below the bins with a place, side by side, a storage type a block
    cl_abap_unit_assert=>assert_false( ls_y1-has_position ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_y1-y > 10 ) ).
    cl_abap_unit_assert=>assert_equals( exp = ls_y1-y
                                        act = ls_y2-y ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_y2-x > ls_y1-x ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_z2-y > ls_y1-y ) ).

    " twelve to a row
    DATA lt_bin TYPE zcerp_if_ewm_rsrc_source=>ty_t_bin.
    DO 13 TIMES.
      INSERT VALUE #( bin = |B{ sy-index }| storage_type = `0050` ) INTO TABLE lt_bin.
    ENDDO.
    lt_place = zcerp_cl_ewm_rsrc_plan=>places_of( lt_bin ).
    SORT lt_place BY y x.
    cl_abap_unit_assert=>assert_equals( exp = lt_place[ 1 ]-x
                                        act = lt_place[ 13 ]-x ).
    cl_abap_unit_assert=>assert_true( xsdbool( lt_place[ 13 ]-y > lt_place[ 12 ]-y ) ).

  ENDMETHOD.

  METHOD items_name_them.

    DATA(lt_item) = zcerp_cl_ewm_rsrc_plan=>items_of(
        places    = VALUE #( ( bin = `A` storage_type = `0010` has_position = abap_true )
                             ( bin = `B` storage_type = `0010` ) )
        resources = VALUE #( ( resource = `FS01` user = `U1` last_bin = `A` last_minutes = 1
                               orders = VALUE #( ( `1` ) ) )
                             ( resource = `FS02` last_bin = `A` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `FS01, FS02`
                                        act = lt_item[ key = `A` ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_item[ key = `A` ]-state ).
    cl_abap_unit_assert=>assert_initial( lt_item[ key = `B` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `without bin coordinates`
                                        act = lt_item[ key = `B` ]-info ).

  ENDMETHOD.

  METHOD areas_per_type.

    DATA(lt_area) = zcerp_cl_ewm_rsrc_plan=>areas_of( VALUE #(
        ( bin = `A` storage_type = `0010` x = 0 y = 10 )
        ( bin = `B` storage_type = `0010` x = 20 y = 10 )
        ( bin = `C` storage_type = `0020` x = 0 y = 30 ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_area ) ).
    DATA(ls_area) = lt_area[ key = `0010` ].
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = ls_area-x ).
    " from 0 - 1 to 20 + 2.4 + 1
    cl_abap_unit_assert=>assert_equals( exp = '24.4'
                                        act = ls_area-width ).
    cl_abap_unit_assert=>assert_equals( exp = `Storage type 0010`
                                        act = ls_area-title ).

  ENDMETHOD.

  METHOD markers.

    DATA(lt_marker) = zcerp_cl_ewm_rsrc_plan=>markers_of(
        places    = VALUE #( ( bin = `A` ) )
        resources = VALUE #( ( resource = `FS01` user = `U1` last_bin = `A` last_minutes = 50 )
                             ( resource = `FS02` last_bin = `GONE` )
                             ( resource = `RF03` ) ) ).

    " a resource without a bin in the plan has no marker
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_marker ) ).
    cl_abap_unit_assert=>assert_equals( exp = `01`
                                        act = lt_marker[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `A`
                                        act = lt_marker[ 1 ]-at ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_marker[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `FS01 (U1)`
                                        act = lt_marker[ 1 ]-title ).

  ENDMETHOD.

ENDCLASS.
