" The live source of the high-bay rack under ABAP Unit: the whole class against
" the mock of business-api - the same calls as on a system, answered by the
" high-bay rack 0010 of the sample warehouse W100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_ewm_rack_source.

    METHODS setup.

    METHODS trays_of_the_rack      FOR TESTING RAISING cx_static_check.
    METHODS tray_with_its_load     FOR TESTING RAISING cx_static_check.
    METHODS blocked_trays          FOR TESTING RAISING cx_static_check.
    METHODS contents_of_the_rack   FOR TESTING RAISING cx_static_check.
    METHODS no_rack                FOR TESTING RAISING cx_static_check.
    METHODS no_input               FOR TESTING RAISING cx_static_check.
    METHODS colours_of_the_rack    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_rack_source_live( ).

  ENDMETHOD.

  METHOD trays_of_the_rack.

    mo_source->rack_read( EXPORTING warehouse    = `W100`
                                    storage_type = `0010`
                          IMPORTING title        = DATA(lv_title)
                                    trays        = DATA(lt_tray)
                                    messages     = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `High rack storage`
                                        act = lv_title ).
    " six rack rows of twenty stacks on three levels, and a fourth level
    " where it holds stock - the aisle A of the count has no stack and no level
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( zcerp_cl_ewm_rack_model=>aisles( lt_tray ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lines( lt_tray ) >= 360 ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_tray[ bin = `A-01-01` ] ) ) ).
    " sorted by rack row, stack and level
    cl_abap_unit_assert=>assert_equals( exp = `01-01-01`
                                        act = lt_tray[ 1 ]-bin ).
    cl_abap_unit_assert=>assert_equals( exp = `01-01-02`
                                        act = lt_tray[ 2 ]-bin ).

  ENDMETHOD.

  METHOD tray_with_its_load.

    mo_source->rack_read( EXPORTING warehouse    = `W100`
                                    storage_type = `0010`
                          IMPORTING trays        = DATA(lt_tray) ).

    " two control cabinets of 85 kg and 0.48 m3 on one pallet
    DATA(ls_tray) = lt_tray[ bin = `03-03-01` ].
    cl_abap_unit_assert=>assert_equals( exp = `03`
                                        act = ls_tray-aisle ).
    cl_abap_unit_assert=>assert_equals( exp = `03`
                                        act = ls_tray-stack ).
    cl_abap_unit_assert=>assert_equals( exp = `01`
                                        act = ls_tray-level ).
    cl_abap_unit_assert=>assert_equals( exp = 1000
                                        act = ls_tray-max_weight ).
    cl_abap_unit_assert=>assert_equals( exp = 170
                                        act = ls_tray-weight ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = ls_tray-weight_unit ).
    cl_abap_unit_assert=>assert_equals( exp = '0.96'
                                        act = ls_tray-volume ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_tray-units ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_tray-max_units ).
    cl_abap_unit_assert=>assert_equals( exp = '0.8'
                                        act = zcerp_cl_ewm_rack_model=>share_of( ls_tray ) ).

  ENDMETHOD.

  METHOD blocked_trays.

    mo_source->rack_read( EXPORTING warehouse    = `W100`
                                    storage_type = `0010`
                          IMPORTING trays        = DATA(lt_tray) ).

    DATA(ls_tray) = lt_tray[ bin = `04-08-01` ].
    cl_abap_unit_assert=>assert_true( ls_tray-putaway_block ).
    cl_abap_unit_assert=>assert_true( ls_tray-removal_block ).
    ls_tray = lt_tray[ bin = `05-10-01` ].
    cl_abap_unit_assert=>assert_true( ls_tray-putaway_block ).
    cl_abap_unit_assert=>assert_false( ls_tray-removal_block ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rack_model=>cs_band-blocked
                                        act = zcerp_cl_ewm_rack_model=>band_of( ls_tray ) ).

  ENDMETHOD.

  METHOD contents_of_the_rack.

    mo_source->rack_read( EXPORTING warehouse    = `W100`
                                    storage_type = `0010`
                          IMPORTING contents     = DATA(lt_content) ).

    " only the stock of the rack - not that of the picking area
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_content[ bin = `PICK-07` ] ) ) ).

    DATA(ls_content) = lt_content[ bin = `03-03-02` ].
    cl_abap_unit_assert=>assert_equals( exp = `900102`
                                        act = ls_content-handling_unit ).
    cl_abap_unit_assert=>assert_equals( exp = `P-109`
                                        act = ls_content-product ).
    cl_abap_unit_assert=>assert_equals( exp = 36
                                        act = ls_content-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = 756
                                        act = ls_content-weight ).
    cl_abap_unit_assert=>assert_equals( exp = `M3`
                                        act = ls_content-volume_unit ).

    " loose on its bin, with a batch
    ls_content = lt_content[ bin = `04-06-03` ].
    cl_abap_unit_assert=>assert_initial( ls_content-handling_unit ).
    cl_abap_unit_assert=>assert_equals( exp = `F2612`
                                        act = ls_content-batch ).

  ENDMETHOD.

  METHOD no_rack.

    " the goods receipt zone has bins, but none with an aisle, a stack and a level
    mo_source->rack_read( EXPORTING warehouse    = `W100`
                                    storage_type = `9010`
                          IMPORTING trays        = DATA(lt_tray)
                                    messages     = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_tray ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD no_input.

    mo_source->rack_read( EXPORTING warehouse    = ``
                                    storage_type = `0010`
                          IMPORTING trays        = DATA(lt_tray)
                                    messages     = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_tray ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

  ENDMETHOD.

  METHOD colours_of_the_rack.

    mo_source->rack_read( EXPORTING warehouse    = `W100`
                                    storage_type = `0010`
                          IMPORTING trays        = DATA(lt_tray) ).

    " the sample rack shows every colour
    DATA(lt_legend) = zcerp_cl_ewm_rack_model=>legend( lt_tray ).
    LOOP AT lt_legend INTO DATA(ls_legend).
      cl_abap_unit_assert=>assert_true( act = xsdbool( ls_legend-count > 0 )
                                        msg = ls_legend-band ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lt_legend[ band = zcerp_cl_ewm_rack_model=>cs_band-blocked ]-count ).

  ENDMETHOD.

ENDCLASS.
