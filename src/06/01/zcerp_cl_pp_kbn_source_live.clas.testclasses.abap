" The live source of the kanban board under ABAP Unit: the whole class
" against the mock of business-api - the same calls as on a system,
" answered by the four sample control cycles of plant 1000.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pp_kbn_source.

    METHODS setup.
    METHODS plant
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_kbn_source=>ty_t_container.

    METHODS no_filter        FOR TESTING RAISING cx_static_check.
    METHODS containers       FOR TESTING RAISING cx_static_check.
    METHODS by_supply_area   FOR TESTING RAISING cx_static_check.
    METHODS empty_replenish  FOR TESTING RAISING cx_static_check.
    METHODS refused          FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pp_kbn_source_live( ).

  ENDMETHOD.

  METHOD plant.

    mo_source->containers_read( EXPORTING filter     = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) ) )
                                IMPORTING containers = result ).

  ENDMETHOD.

  METHOD no_filter.

    mo_source->containers_read( EXPORTING filter   = VALUE #( )
                                IMPORTING messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD containers.

    DATA(lt_container) = plant( ).
    cl_abap_unit_assert=>assert_equals( exp = 14
                                        act = lines( lt_container ) ).
    DATA(ls_first) = lt_container[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `10001`
                                        act = ls_first-container ).
    cl_abap_unit_assert=>assert_equals( exp = `R-300`
                                        act = ls_first-material ).
    cl_abap_unit_assert=>assert_not_initial( ls_first-description ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_kbn_source=>c_strategy-external
                                        act = ls_first-strategy ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_kbn_source=>c_strategy-in_house
                                        act = lt_container[ container = `10013` ]-strategy ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_kbn_source=>c_element-planned_order
                                        act = lt_container[ container = `10013` ]-element_kind ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_kbn_source=>c_strategy-transfer
                                        act = lt_container[ container = `10005` ]-strategy ).

  ENDMETHOD.

  METHOD by_supply_area.

    mo_source->containers_read( EXPORTING filter     = VALUE #( supply_area = VALUE #( ( sign = `I` option = `EQ` low = `PSA-ASSY2` ) ) )
                                IMPORTING containers = DATA(lt_container) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_container ) ).

  ENDMETHOD.

  METHOD empty_replenish.

    mo_source->status_set( EXPORTING container = `10002`
                                     status    = zcerp_if_pp_kbn_source=>c_status-empty
                           IMPORTING messages  = DATA(lt_message)
                                     is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    DATA(lt_container) = plant( ).
    DATA(ls_container) = lt_container[ container = `10002` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_kbn_source=>c_status-empty
                                        act = ls_container-status ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_kbn_source=>c_element-purchase
                                        act = ls_container-element_kind ).

  ENDMETHOD.

  METHOD refused.

    mo_source->status_set( EXPORTING container = `10001`
                                     status    = zcerp_if_pp_kbn_source=>c_status-full
                           IMPORTING messages  = DATA(lt_message)
                                     is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
