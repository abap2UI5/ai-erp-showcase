" The live source of the confirmation analysis under ABAP Unit: the whole
" class against the mock of business-api - the confirmations of the sample
" orders of plant 1000.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pp_ana_source.

    METHODS setup.
    METHODS plant
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

    METHODS no_plant        FOR TESTING RAISING cx_static_check.
    METHODS plant_counts    FOR TESTING RAISING cx_static_check.
    METHODS by_work_center  FOR TESTING RAISING cx_static_check.
    METHODS by_period       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pp_ana_source_live( ).

  ENDMETHOD.

  METHOD plant.

    result = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) ).

  ENDMETHOD.

  METHOD no_plant.

    mo_source->confirmations_read( EXPORTING filter   = VALUE #( )
                                   IMPORTING messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD plant_counts.

    mo_source->confirmations_read( EXPORTING filter        = VALUE #( plant = plant( ) )
                                   IMPORTING confirmations = DATA(lt_confirmation)
                                             orders        = DATA(lt_order)
                                             messages      = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " sixteen confirmations, less the cancelled one and its cancellation
    cl_abap_unit_assert=>assert_equals( exp = 14
                                        act = lines( lt_confirmation ) ).
    DATA(ls_first) = lt_confirmation[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `1000105`
                                        act = ls_first-order ).
    cl_abap_unit_assert=>assert_equals( exp = `TURN-01`
                                        act = ls_first-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = `Setup scrap`
                                        act = ls_first-reason_text ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_first-scrap ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_order ) ).
    DATA(ls_order) = lt_order[ order = `1000105` ].
    cl_abap_unit_assert=>assert_equals( exp = `0020`
                                        act = ls_order-last_operation ).
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = ls_order-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_order-material ).

  ENDMETHOD.

  METHOD by_work_center.

    mo_source->confirmations_read( EXPORTING filter        = VALUE #( plant       = plant( )
                                                                      work_center = VALUE #( ( sign = `I` option = `EQ` low = `TEST-01` ) ) )
                                   IMPORTING confirmations = DATA(lt_confirmation) ).
    " 4713/1 and 4732/1 - 4713/2 is cancelled by 4713/3
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_confirmation ) ).

  ENDMETHOD.

  METHOD by_period.

    mo_source->confirmations_read( EXPORTING filter        = VALUE #( plant     = plant( )
                                                                      date_from = '20261201' )
                                   IMPORTING confirmations = DATA(lt_confirmation) ).
    " 4711/2, 4712/1, 4713/1, 4731/1, 4732/1
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_confirmation ) ).

  ENDMETHOD.

ENDCLASS.
