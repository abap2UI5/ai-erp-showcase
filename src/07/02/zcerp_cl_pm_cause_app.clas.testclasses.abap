" What the damage analysis makes of the notifications, under ABAP Unit: the
" category of a notification, the categories with their count or hours
" of downtime and the tree of the mind map. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS notifs
      RETURNING
        VALUE(result) TYPE zcerp_if_pm_ntf_source=>ty_t_notif.

    METHODS category_of_notif FOR TESTING RAISING cx_static_check.
    METHODS counted           FOR TESTING RAISING cx_static_check.
    METHODS by_downtime       FOR TESTING RAISING cx_static_check.
    METHODS tree_of_causes    FOR TESTING RAISING cx_static_check.
    METHODS tree_of_nothing   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD notifs.

    result = VALUE #( ( notif = `1` damage = `Leakage`        part = `Pump housing`     equipment_text = `P-101` downtime = '3.5' )
                      ( notif = `2` damage = `Wear`           part = `Impeller`         equipment_text = `P-101` downtime = 6 )
                      ( notif = `3` damage = `Leakage`        part = `Discharge nozzle` equipment_text = `P-102` )
                      ( notif = `4` damage = `Bearing damage` part = `Bearing block`    equipment_text = `P-102` downtime = 2 )
                      ( notif = `5` damage = `Leakage`        part = `Pump housing`     equipment_text = `P-101` downtime = 1 )
                      ( notif = `6` ) ).

  ENDMETHOD.

  METHOD category_of_notif.

    DATA(lt_notif) = notifs( ).
    DATA(ls_notif) = lt_notif[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `Leakage`
                                        act = zcerp_cl_pm_cause_app=>category_of( notif = ls_notif
                                                                                  by    = zcerp_cl_pm_cause_app=>c_by-damage ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Pump housing`
                                        act = zcerp_cl_pm_cause_app=>category_of( notif = ls_notif
                                                                                  by    = zcerp_cl_pm_cause_app=>c_by-part ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-101`
                                        act = zcerp_cl_pm_cause_app=>category_of( notif = ls_notif
                                                                                  by    = zcerp_cl_pm_cause_app=>c_by-equipment ) ).
    cl_abap_unit_assert=>assert_equals( exp = `not specified`
                                        act = zcerp_cl_pm_cause_app=>category_of( notif = lt_notif[ 6 ]
                                                                                  by    = zcerp_cl_pm_cause_app=>c_by-damage ) ).

  ENDMETHOD.

  METHOD counted.

    DATA(lt_category) = zcerp_cl_pm_cause_app=>categories( notifs  = notifs( )
                                                           by      = zcerp_cl_pm_cause_app=>c_by-damage
                                                           measure = zcerp_cl_pm_cause_app=>c_measure-count ).

    " the largest first, a tie by its label
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_category ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Leakage`
                                        act = lt_category[ 1 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 3 )
                                        act = lt_category[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `Bearing damage`
                                        act = lt_category[ 2 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = `not specified`
                                        act = lt_category[ 4 ]-label ).

  ENDMETHOD.

  METHOD by_downtime.

    DATA(lt_category) = zcerp_cl_pm_cause_app=>categories( notifs  = notifs( )
                                                           by      = zcerp_cl_pm_cause_app=>c_by-equipment
                                                           measure = zcerp_cl_pm_cause_app=>c_measure-downtime ).

    " the notifications without downtime count for nothing
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_category ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-101`
                                        act = lt_category[ 1 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( '10.5' )
                                        act = lt_category[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( 2 )
                                        act = lt_category[ 2 ]-value ).

  ENDMETHOD.

  METHOD tree_of_causes.

    DATA(lt_row) = zcerp_cl_pm_cause_app=>cause_tree( notifs( ) ).

    " the root, five object parts, one damage under each
    cl_abap_unit_assert=>assert_equals( exp = 11
                                        act = lines( lt_row ) ).
    DATA(ls_root) = lt_row[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `ROOT`
                                        act = ls_root-key ).
    cl_abap_unit_assert=>assert_initial( ls_root-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `6 notifications, 12.5 h downtime`
                                        act = ls_root-tags ).

    " the most frequent object part first, under the root
    DATA(ls_part) = lt_row[ 2 ].
    cl_abap_unit_assert=>assert_equals( exp = `Pump housing`
                                        act = ls_part-topic ).
    cl_abap_unit_assert=>assert_equals( exp = `ROOT`
                                        act = ls_part-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `2 notifications, 4.5 h downtime`
                                        act = ls_part-tags ).

    " its damage under it
    DATA(ls_damage) = lt_row[ 3 ].
    cl_abap_unit_assert=>assert_equals( exp = `Leakage`
                                        act = ls_damage-topic ).
    cl_abap_unit_assert=>assert_equals( exp = ls_part-key
                                        act = ls_damage-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `2 notifications, 4.5 h downtime`
                                        act = ls_damage-tags ).

    " a tie by the text; without downtime no hours
    cl_abap_unit_assert=>assert_equals( exp = `Bearing block`
                                        act = lt_row[ 4 ]-topic ).
    cl_abap_unit_assert=>assert_equals( exp = `1 notification, 2 h downtime`
                                        act = lt_row[ 4 ]-tags ).
    cl_abap_unit_assert=>assert_equals( exp = `Discharge nozzle`
                                        act = lt_row[ 6 ]-topic ).
    cl_abap_unit_assert=>assert_equals( exp = `1 notification`
                                        act = lt_row[ 6 ]-tags ).

    " a notification without part and damage under not specified
    DATA(ls_none) = lt_row[ topic = `not specified` parent = `ROOT` ].
    cl_abap_unit_assert=>assert_equals( exp = `not specified`
                                        act = lt_row[ parent = ls_none-key ]-topic ).

    " every key once, every parent a key
    LOOP AT lt_row INTO DATA(ls_row).
      cl_abap_unit_assert=>assert_equals( exp = 1
                                          act = REDUCE i( INIT n = 0
                                                          FOR ls_other IN lt_row WHERE ( key = ls_row-key )
                                                          NEXT n = n + 1 ) ).
      IF ls_row-parent IS NOT INITIAL.
        cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_row[ key = ls_row-parent ] ) ) ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD tree_of_nothing.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_cause_app=>cause_tree( VALUE #( ) ) ).

  ENDMETHOD.

ENDCLASS.
