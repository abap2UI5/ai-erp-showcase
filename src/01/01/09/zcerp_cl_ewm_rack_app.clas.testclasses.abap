" The key figures above the rack: how many trays, how many hold
" something, how full they are on average.

CLASS ltcl_kpis DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS of_all_and_of_one_aisle FOR TESTING RAISING cx_static_check.
    METHODS of_nothing              FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_kpis IMPLEMENTATION.

  METHOD of_all_and_of_one_aisle.

    DATA(lt_tray) = VALUE zcerp_if_ewm_rack_source=>ty_t_tray(
        max_weight = 1000 max_volume = '1.2' max_units = 2
        ( bin = `01-01-01` aisle = `01` weight = 900 units = 1 )
        ( bin = `01-01-02` aisle = `01` )
        ( bin = `02-01-01` aisle = `02` volume = '0.6' units = 1 ) ).

    zcerp_cl_ewm_rack_app=>kpis( EXPORTING trays = lt_tray
                                 IMPORTING count = DATA(lv_count)
                                           used  = DATA(lv_used)
                                           share = DATA(lv_share) ).
    cl_abap_unit_assert=>assert_equals( exp = `3`
                                        act = lv_count ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lv_used ).
    " 90 %, 0 % and 50 %
    cl_abap_unit_assert=>assert_equals( exp = `47 %`
                                        act = lv_share ).

    zcerp_cl_ewm_rack_app=>kpis( EXPORTING trays = lt_tray
                                           aisle = `01`
                                 IMPORTING count = lv_count
                                           used  = lv_used
                                           share = lv_share ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lv_count ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lv_used ).
    cl_abap_unit_assert=>assert_equals( exp = `45 %`
                                        act = lv_share ).

  ENDMETHOD.

  METHOD of_nothing.

    zcerp_cl_ewm_rack_app=>kpis( EXPORTING trays = VALUE #( )
                                 IMPORTING count = DATA(lv_count)
                                           share = DATA(lv_share) ).
    cl_abap_unit_assert=>assert_equals( exp = `0`
                                        act = lv_count ).
    cl_abap_unit_assert=>assert_initial( lv_share ).

  ENDMETHOD.

ENDCLASS.
