" How the rows of the demo configuration become the movement types posted.

CLASS ltcl_settings DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS nothing_set_up    FOR TESTING.
    METHODS one_kind_replaced FOR TESTING.
    METHODS unknown_kind      FOR TESTING.

ENDCLASS.


CLASS ltcl_settings IMPLEMENTATION.

  METHOD nothing_set_up.

    DATA(lt_set) = zcerp_cl_im_move_settings=>sets_of( VALUE #( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = lines( lt_set ) ).
    cl_abap_unit_assert=>assert_equals( exp = `311`
                                        act = zcerp_cl_im_move_settings=>posted_of( sets          = lt_set
                                                                                    movement_type = `311` ) ).

  ENDMETHOD.

  METHOD one_kind_replaced.

    DATA(lt_set) = zcerp_cl_im_move_settings=>sets_of( VALUE #( ( movement_type = `201` posted_type = `z01` )
                                                                ( movement_type = `261` posted_type = `` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `Z01`
                                        act = zcerp_cl_im_move_settings=>posted_of( sets          = lt_set
                                                                                    movement_type = `201` ) ).
    " a row without a movement type changes nothing
    cl_abap_unit_assert=>assert_equals( exp = `261`
                                        act = zcerp_cl_im_move_settings=>posted_of( sets          = lt_set
                                                                                    movement_type = `261` ) ).

  ENDMETHOD.

  METHOD unknown_kind.

    DATA(lt_set) = zcerp_cl_im_move_settings=>sets_of( VALUE #( ( movement_type = `999` posted_type = `Z99` ) ) ).

    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_set[ movement_type = `999` ] ) ) ).
    " the reservation brings its own movement type
    cl_abap_unit_assert=>assert_equals( exp = `RES`
                                        act = zcerp_cl_im_move_settings=>posted_of( sets          = lt_set
                                                                                    movement_type = `RES` ) ).

  ENDMETHOD.

ENDCLASS.
