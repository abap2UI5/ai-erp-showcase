" What the equipment app makes of the technical objects, under ABAP Unit:
" the nodes of the hierarchy, the search, the parts of the 3D model in the
" colour of their notifications (with zcerp_cl_pm_equi_model) and the
" limits of the control chart. The screen itself is run on the test
" backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS objects
      RETURNING
        VALUE(result) TYPE zcerp_if_pm_equi_source=>ty_t_object.

    METHODS nodes_of_objects  FOR TESTING RAISING cx_static_check.
    METHODS search_objects    FOR TESTING RAISING cx_static_check.
    METHODS model_of_type     FOR TESTING RAISING cx_static_check.
    METHODS parts_of_notifs   FOR TESTING RAISING cx_static_check.
    METHODS limits_of_range   FOR TESTING RAISING cx_static_check.
    METHODS limits_computed   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD objects.

    result = VALUE #( ( key = `1000`        kind = `F` text = `Plant 1000` )
                      ( key = `1000-CW`     kind = `F` parent = `1000` text = `Cooling water` )
                      ( key = `10000101`    kind = `E` parent = `1000-CW` text = `Centrifugal pump P-101` type = `PUMP`
                        open_notifs = 2 priority = `1` )
                      ( key = `10000102`    kind = `E` parent = `10000101` text = `Electric motor M-101` type = `MOTOR`
                        open_notifs = 1 priority = `3` )
                      ( key = `10000199`    kind = `E` parent = `1000-XX` text = `Without location` type = `X` ) ).

  ENDMETHOD.

  METHOD nodes_of_objects.

    DATA(lt_node) = zcerp_cl_pm_equi_app=>nodes_map( objects( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_node ) ).
    DATA(ls_top) = lt_node[ key = `1000` ].
    cl_abap_unit_assert=>assert_equals( exp = `FL`
                                        act = ls_top-initials ).
    cl_abap_unit_assert=>assert_initial( ls_top-state ).

    DATA(ls_pump) = lt_node[ key = `10000101` ].
    cl_abap_unit_assert=>assert_equals( exp = `1000-CW`
                                        act = ls_pump-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `PU`
                                        act = ls_pump-initials ).
    cl_abap_unit_assert=>assert_equals( exp = `2 open notifications`
                                        act = ls_pump-unit ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_org_chart=>cs_state-error
                                        act = ls_pump-state ).

    DATA(ls_motor) = lt_node[ key = `10000102` ].
    cl_abap_unit_assert=>assert_equals( exp = `1 open notification`
                                        act = ls_motor-unit ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_org_chart=>cs_state-warning
                                        act = ls_motor-state ).

    " a parent that is not there: at the top
    DATA(ls_alone) = lt_node[ key = `10000199` ].
    cl_abap_unit_assert=>assert_initial( ls_alone-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `X`
                                        act = ls_alone-initials ).

  ENDMETHOD.

  METHOD search_objects.

    cl_abap_unit_assert=>assert_equals( exp = `10000101`
                                        act = zcerp_cl_pm_equi_app=>search_hit( objects = objects( )
                                                                                search  = `p-101` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `10000102`
                                        act = zcerp_cl_pm_equi_app=>search_hit( objects = objects( )
                                                                                search  = ` 102 ` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_equi_app=>search_hit( objects = objects( )
                                                                           search  = `Compressor` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_equi_app=>search_hit( objects = objects( )
                                                                           search  = `` ) ).

  ENDMETHOD.

  METHOD model_of_type.

    cl_abap_unit_assert=>assert_char_cp( exp = `{"asset":*`
                                         act = zcerp_cl_pm_equi_model=>gltf( `pump` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_equi_model=>gltf( `MOTOR` ) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Suction_Pipe` ) ( `Suction_Flange` ) )
                                        act = zcerp_cl_pm_equi_model=>nodes( type      = `PUMP`
                                                                             part_code = `0060` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_equi_model=>nodes( type      = `PUMP`
                                                                        part_code = `0100` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_equi_model=>nodes( type      = `MOTOR`
                                                                        part_code = `0040` ) ).

    cl_abap_unit_assert=>assert_equals( exp = `0040`
                                        act = zcerp_cl_pm_equi_model=>part_code( type = `PUMP`
                                                                                 node = `Motor_Feet` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_equi_model=>part_code( type = `PUMP`
                                                                            node = `Unknown` ) ).

  ENDMETHOD.

  METHOD parts_of_notifs.

    DATA(lt_part) = zcerp_cl_pm_equi_app=>parts_map(
        type   = `PUMP`
        notifs = VALUE #( ( notif = `1` part_code = `0030` part = `Coupling` completed = abap_true )
                          ( notif = `2` part_code = `0030` part = `Coupling` )
                          ( notif = `3` part_code = `0010` part = `Impeller` completed = abap_true )
                          ( notif = `4` part_code = `0100` part = `Belt` )
                          ( notif = `5` ) ) ).

    " the coupling open, the impeller completed, the belt is not on a pump
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_part ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_model_viewer=>cs_state-error
                                        act = lt_part[ name = `Coupling` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Coupling`
                                        act = lt_part[ name = `Coupling` ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_model_viewer=>cs_state-warning
                                        act = lt_part[ name = `Impeller` ]-state ).

    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_equi_app=>parts_map( type   = `MOTOR`
                                                                          notifs = VALUE #( ( part_code = `0040` ) ) ) ).

  ENDMETHOD.

  METHOD limits_of_range.

    DATA(ls_limits) = zcerp_cl_pm_equi_app=>limits_of(
        point  = VALUE #( has_min = abap_true min = 20 has_max = abap_true max = 80 )
        values = VALUE #( ( CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 50 ) )
                          ( CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 52 ) )
                          ( CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 49 ) ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 80 )
                                        act = ls_limits-ucl ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 20 )
                                        act = ls_limits-lcl ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 50 )
                                        act = ls_limits-center ).

    " with a target value it is the centre
    ls_limits = zcerp_cl_pm_equi_app=>limits_of(
        point  = VALUE #( has_min = abap_true min = '6.5' has_max = abap_true max = '8.5' target = '7.5' )
        values = VALUE #( ( CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 7 ) )
                          ( CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 8 ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( '7.5' )
                                        act = ls_limits-center ).

  ENDMETHOD.

  METHOD limits_computed.

    DATA(lt_value) = VALUE z2ui5_cl_cci_chartjs_cfg=>ty_t_value( ( CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 2 ) )
                                                                   ( CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 4 ) )
                                                                   ( CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 6 ) ) ).

    " no range: the mean and three sigma
    DATA(ls_limits) = zcerp_cl_pm_equi_app=>limits_of( point  = VALUE #( )
                                                       values = lt_value ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_chartjs_cfg=>control_limits( lt_value )
                                        act = ls_limits ).

    " only an upper limit: that one fixed, the lower computed
    ls_limits = zcerp_cl_pm_equi_app=>limits_of( point  = VALUE #( has_max = abap_true max = '7.1' )
                                                 values = lt_value ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( '7.1' )
                                        act = ls_limits-ucl ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_chartjs_cfg=>control_limits( lt_value )-lcl
                                        act = ls_limits-lcl ).

  ENDMETHOD.

ENDCLASS.
