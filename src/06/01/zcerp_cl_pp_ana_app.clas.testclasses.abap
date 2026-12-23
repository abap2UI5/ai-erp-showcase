" The figures of the confirmation analysis: scrap per reason, the machine
" time per piece, what remains of an order and the counts - static, without
" a client.

CLASS ltcl_figures DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS confirmations
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_ana_source=>ty_t_confirmation.

    METHODS pareto_by_reason FOR TESTING RAISING cx_static_check.
    METHODS cycle_per_piece  FOR TESTING RAISING cx_static_check.
    METHODS remaining_by_day FOR TESTING RAISING cx_static_check.
    METHODS kpis             FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_figures IMPLEMENTATION.

  METHOD confirmations.

    result = VALUE #( unit = `PC`
      ( order = `1000105` operation = `0020` work_center = `ASSY-01` date = '20261125' yield = 8 scrap = 1
        reason = `0001` reason_text = `Material defect` machine_time = 18 )
      ( order = `1000105` operation = `0020` work_center = `ASSY-01` date = '20261124' yield = 9 scrap = 1
        reason = `0003` reason_text = `Operating error` machine_time = 20 )
      ( order = `1000105` operation = `0020` work_center = `ASSY-01` date = '20261125' yield = 3
        machine_time = 6 )
      ( order = `1000105` operation = `0010` work_center = `TURN-01` date = '20261120' yield = 6 scrap = 2
        reason = `0001` reason_text = `Material defect` machine_time = 16 )
      ( order = `1000101` operation = `0010` work_center = `TURN-01` date = '20261130' yield = 20 ) ).

  ENDMETHOD.

  METHOD pareto_by_reason.

    DATA(lt_item) = zcerp_cl_pp_ana_app=>pareto_items( confirmations( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_item[ label = `Material defect` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_item[ label = `Operating error` ]-value ).

  ENDMETHOD.

  METHOD cycle_per_piece.

    zcerp_cl_pp_ana_app=>cycle_times( EXPORTING confirmations = confirmations( )
                                                work_center   = `ASSY-01`
                                      IMPORTING labels        = DATA(lt_label)
                                                values        = DATA(lt_value) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_value ) ).
    " by date: 20 minutes for 10 pieces first
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_value[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `24.11. 1000105/0020`
                                        act = lt_label[ 1 ] ).
    " without machine time: not on the chart
    zcerp_cl_pp_ana_app=>cycle_times( EXPORTING confirmations = confirmations( )
                                                work_center   = `TURN-01`
                                      IMPORTING values        = lt_value ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_value ) ).

  ENDMETHOD.

  METHOD remaining_by_day.

    DATA(lt_day) = zcerp_cl_pp_ana_app=>remaining( order         = VALUE #( order = `1000105` quantity = 30
                                                                            last_operation = `0020` )
                                                   confirmations = confirmations( ) ).
    " 24.11.: 30 - 9; 25.11.: two confirmations, 21 - 8 - 3
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_day ) ).
    cl_abap_unit_assert=>assert_equals( exp = 21
                                        act = lt_day[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = lt_day[ 2 ]-value ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_ana_app=>remaining( order         = VALUE #( order = `1000105` quantity = 30 )
                                                                        confirmations = confirmations( ) ) ).

  ENDMETHOD.

  METHOD kpis.

    DATA(ls_kpi) = zcerp_cl_pp_ana_app=>kpi_compute( confirmations( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `5`
                                        act = ls_kpi-count ).
    cl_abap_unit_assert=>assert_equals( exp = `46`
                                        act = ls_kpi-yield ).
    cl_abap_unit_assert=>assert_equals( exp = `4`
                                        act = ls_kpi-scrap ).
    " 4 of 50
    cl_abap_unit_assert=>assert_equals( exp = `8,0 %`
                                        act = ls_kpi-rate ).

  ENDMETHOD.

ENDCLASS.
